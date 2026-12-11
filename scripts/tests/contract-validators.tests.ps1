[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$root = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))
$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("cursor-contract-tests-" + [guid]::NewGuid().ToString('N'))
$pwsh = Join-Path $PSHOME 'pwsh'
$python = (Get-Command python -ErrorAction Stop).Source
New-Item -ItemType Directory -Path $temp -Force | Out-Null

function Write-JsonFixture([string]$Path, $Value) {
  $json = ConvertTo-Json -InputObject $Value -Depth 40
  [System.IO.File]::WriteAllText($Path, $json, [System.Text.UTF8Encoding]::new($false))
}

function Set-JsonProperty($Object, [string]$Name, $Value) {
  if ($null -eq $Object) {
    throw "Cannot set JSON property [$Name] on a null object."
  }
  $Object | Add-Member -MemberType NoteProperty -Name $Name -Value $Value -Force
}

function Invoke-Validator([string]$Script, $Contract, $Observed, [int]$ExpectedExit, [string]$Label) {
  $contractPath = Join-Path $temp 'contract.json'
  $observedPath = Join-Path $temp 'observed.json'
  Write-JsonFixture $contractPath $Contract
  Write-JsonFixture $observedPath $Observed
  $output = & $pwsh -NoLogo -NoProfile -File $Script -ContractPath $contractPath -ObservedPath $observedPath 2>&1
  $actualExit = $LASTEXITCODE
  if ($actualExit -ne $ExpectedExit) {
    $details = ($output | ForEach-Object { [string]$_ }) -join [Environment]::NewLine
    throw "$Label expected exit $ExpectedExit but got $actualExit. $details"
  }
  Write-Host "PASS: $Label"
}

function Invoke-SchemaValidator($Contract, [int]$ExpectedExit, [string]$Label) {
  $contractPath = Join-Path $temp 'schema-contract.json'
  Write-JsonFixture $contractPath $Contract
  $output = & $python $schemaScript --schema $schemaPath --contract $contractPath 2>&1
  $actualExit = $LASTEXITCODE
  if ($actualExit -ne $ExpectedExit) {
    $details = ($output | ForEach-Object { [string]$_ }) -join [Environment]::NewLine
    throw "$Label expected exit $ExpectedExit but got $actualExit. $details"
  }
  Write-Host "PASS: $Label"
}

try {
  $crossScript = Join-Path $root 'scripts\cross-layer\validate-contract.ps1'
  $schemaScript = Join-Path $root 'scripts\cross-layer\validate-json-schema.py'
  $schemaPath = Join-Path $root 'contracts\cross-layer-contract.schema.json'
  $backendScript = Join-Path $root 'scripts\backend\validate-state-contract.ps1'
  $uiScript = Join-Path $root 'scripts\ui\validate-design-contract.ps1'

  # Legacy request/response contracts remain valid for existing consumers.
  $cross = [ordered]@{
    version = '1'
    operation = @{ name = 'listItems'; kind = 'REST'; method = 'GET'; route = '/items'; version = 'v1' }
    request = @{ fields = @(@{ name = 'status'; type = 'string'; nullable = $false; required = $true; enum = @('OPEN', 'CLOSED') }) }
    response = @{ fields = @(@{ name = 'items'; type = 'Item[]'; nullable = $false; required = $true }) }
    errors = @(@{ code = 'NOT_FOUND'; httpStatus = 404; retryable = $false; messagePolicy = 'safe' })
    authorization = @{ required = $true; roles = @('ADMIN'); permissions = @('items.read') }
    stateTransition = @{ current = 'OPEN'; action = 'close'; next = 'CLOSED'; idempotent = $false }
    asyncEffects = @(@{ name = 'audit'; timing = 'afterCommit'; retryable = $true; idempotent = $true })
  }
  $crossObserved = $cross | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  Invoke-SchemaValidator $cross 0 'JSON Schema accepts the legacy request/response format'
  Invoke-Validator $crossScript $cross $crossObserved 0 'contract validator accepts matching legacy evidence'

  # Every supported boundary kind must pass the real Draft 2020-12 schema validator.
  foreach ($kind in @('REST', 'GraphQL', 'RPC', 'event', 'file', 'CLI', 'database', 'module', 'other')) {
    $kindContract = [ordered]@{
      version = '1'
      operation = @{ name = "sample-$kind"; kind = $kind; version = 'v1' }
      input = @{ fields = @() }
    }
    Invoke-SchemaValidator $kindContract 0 "JSON Schema accepts boundary kind [$kind]"
  }

  # One-way event: input only, no response and no error response.
  $event = [ordered]@{
    version = '1'
    operation = @{ name = 'auditEvent'; kind = 'event'; version = '2026-01' }
    input = @{ fields = @(@{ name = 'eventId'; type = 'string'; nullable = $false; required = $true }) }
  }
  $eventObserved = $event | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  Invoke-SchemaValidator $event 0 'JSON Schema accepts one-way event without output/errors'
  Invoke-Validator $crossScript $event $eventObserved 0 'validator accepts one-way event without output/errors'

  # Output-only operation: a no-argument query/export may legitimately have no input object.
  $outputOnly = [ordered]@{
    version = '1'
    operation = @{ name = 'exportDefaults'; kind = 'CLI' }
    output = @{ fields = @(@{ name = 'content'; type = 'file-bytes'; nullable = $false; required = $true }) }
  }
  $outputObserved = $outputOnly | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  Invoke-SchemaValidator $outputOnly 0 'JSON Schema accepts output-only operation'
  Invoke-Validator $crossScript $outputOnly $outputObserved 0 'validator accepts output-only operation'

  # Invalid kind, missing both directions, and conflicting aliases are rejected by JSON Schema.
  $invalidKind = $event | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  $invalidKind.operation.kind = 'UNSUPPORTED_PROTOCOL'
  Invoke-SchemaValidator $invalidKind 1 'JSON Schema rejects unsupported boundary kind'

  $missingDirections = [ordered]@{
    version = '1'
    operation = @{ name = 'emptyOperation'; kind = 'other' }
  }
  Invoke-SchemaValidator $missingDirections 1 'JSON Schema rejects operation without input or output'

  $conflictingAliases = $cross | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  Set-JsonProperty $conflictingAliases 'input' $conflictingAliases.request
  Invoke-SchemaValidator $conflictingAliases 1 'JSON Schema rejects simultaneous canonical and legacy aliases'

  # Runtime validation compares protocol version and contract-significant metadata.
  $versionContract = $cross | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  $versionObserved = $cross | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  $versionContract.operation.version = 'v1'
  $versionObserved.operation.version = 'v2'
  Invoke-Validator $crossScript $versionContract $versionObserved 1 'validator rejects protocol version mismatch'

  $metadataContract = $cross | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  $metadataObserved = $cross | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  Set-JsonProperty $metadataContract.operation 'metadata' @{ producer = 'service-a'; compatibility = 'strict' }
  Set-JsonProperty $metadataObserved.operation 'metadata' @{ compatibility = 'strict'; producer = 'service-b' }
  Invoke-Validator $crossScript $metadataContract $metadataObserved 1 'validator rejects operation metadata mismatch regardless of key order'

  $fieldMetadataContract = $cross | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  $fieldMetadataObserved = $cross | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  Set-JsonProperty $fieldMetadataContract.request.fields[0] 'metadata' @{ source = 'persisted-record'; owner = 'record-subject' }
  Set-JsonProperty $fieldMetadataObserved.request.fields[0] 'metadata' @{ source = 'authenticated-actor'; owner = 'caller' }
  Invoke-Validator $crossScript $fieldMetadataContract $fieldMetadataObserved 1 'validator rejects field provenance/ownership metadata mismatch'

  $wrongTopLevelVersion = $cross | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  $wrongTopLevelObserved = $cross | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  $wrongTopLevelObserved.version = '2'
  Invoke-Validator $crossScript $wrongTopLevelVersion $wrongTopLevelObserved 1 'validator rejects contract document version mismatch'

  # Existing state and UI validators remain covered.
  $crossMissingState = $crossObserved | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  $crossMissingState.PSObject.Properties.Remove('stateTransition')
  Invoke-Validator $crossScript $cross $crossMissingState 1 'contract validator rejects missing state transition'

  $crossWrongOperation = $crossObserved | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  $crossWrongOperation.operation.kind = 'GraphQL'
  Invoke-Validator $crossScript $cross $crossWrongOperation 1 'contract validator rejects operation kind mismatch'

  $crossWrongEffect = $crossObserved | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  $crossWrongEffect.asyncEffects[0].timing = 'async'
  Invoke-Validator $crossScript $cross $crossWrongEffect 1 'contract validator rejects async timing mismatch'

  $crossDelimiterContract = $crossObserved | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  $crossDelimiterObserved = $crossObserved | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  $crossDelimiterContract.request.fields[0].enum = @('a|b', 'c')
  $crossDelimiterObserved.request.fields[0].enum = @('a', 'b|c')
  Invoke-Validator $crossScript $crossDelimiterContract $crossDelimiterObserved 1 'contract validator rejects string-set delimiter collisions'

  $crossCaseMismatch = $crossObserved | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  $crossCaseMismatch.request.fields[0].name = 'Status'
  Invoke-Validator $crossScript $cross $crossCaseMismatch 1 'contract validator rejects case-sensitive field name mismatch'

  $backend = [ordered]@{
    version = '1'
    states = @('DRAFT', 'APPROVED')
    transitions = @(@{
      current = 'DRAFT'; action = 'approve'; allowed = $true; next = 'APPROVED'; idempotent = $false
      sideEffects = @('audit')
      authorization = @{ required = $true; roles = @('ADMIN'); permissions = @('item.approve') }
    })
  }
  $backendObserved = $backend | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  Invoke-Validator $backendScript $backend $backendObserved 0 'backend state validator accepts matching evidence'
  $backendStringBool = $backendObserved | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  $backendStringBool.transitions[0].allowed = 'false'
  Invoke-Validator $backendScript $backend $backendStringBool 1 'backend state validator rejects string booleans'
  $backendDuplicate = $backendObserved | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  $backendDuplicate.transitions += $backendDuplicate.transitions[0]
  Invoke-Validator $backendScript $backend $backendDuplicate 1 'backend state validator rejects duplicate transitions'

  $backendCaseMismatch = $backendObserved | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  $backendCaseMismatch.states[0] = 'draft'
  Invoke-Validator $backendScript $backend $backendCaseMismatch 1 'backend state validator rejects case-sensitive state mismatch'

  $backendDelimiterContract = $backendObserved | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  $backendDelimiterObserved = $backendObserved | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  $backendDelimiterContract.transitions[0].sideEffects = @('audit|log', 'other')
  $backendDelimiterObserved.transitions[0].sideEffects = @('audit', 'log|other')
  Invoke-Validator $backendScript $backendDelimiterContract $backendDelimiterObserved 1 'backend state validator rejects string-set delimiter collisions'

  $backendTupleContract = [ordered]@{
    version = '1'
    states = @('A|B', 'A')
    transitions = @(@{ current = 'A|B'; action = 'C'; allowed = $true })
  }
  $backendTupleObserved = $backendTupleContract | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  $backendTupleObserved.transitions += @{ current = 'A'; action = 'B|C'; allowed = $true }
  Invoke-Validator $backendScript $backendTupleContract $backendTupleObserved 1 'backend state validator rejects transition tuple delimiter collisions'

  $ui = [ordered]@{
    version = '1'
    viewport = @{ width = 1440; height = 900 }
    elements = @(
      @{ id = 'title'; type = 'heading'; order = 0; required = $true; visible = $true; row = 0 },
      @{ id = 'save'; type = 'button'; order = 1; required = $true; visible = $true; row = 0 }
    )
    layout = @{
      containers = @(@{
        id = 'form'; display = 'grid'; columns = @('1fr', '2fr'); rows = @('auto', 'auto')
        expectedItemOrder = @('title', 'save'); sameRowGroups = ,@('title', 'save')
      })
    }
  }
  $uiObserved = $ui | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  Invoke-Validator $uiScript $ui $uiObserved 0 'UI validator accepts matching design evidence'
  $uiExtraContainer = $uiObserved | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  $uiExtraContainer.layout.containers += @{ id = 'unrequested'; display = 'block' }
  Invoke-Validator $uiScript $ui $uiExtraContainer 1 'UI validator rejects extra layout containers'
  $uiWrongRow = $uiObserved | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  $uiWrongRow.elements[1].row = 2
  Invoke-Validator $uiScript $ui $uiWrongRow 1 'UI validator rejects same-row invariant violations'

  $uiWhitespaceContract = $uiObserved | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  $uiWhitespaceObserved = $uiObserved | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  $uiWhitespaceContract.layout.containers[0].columns = @('minmax(0, 1fr)', '2fr')
  $uiWhitespaceObserved.layout.containers[0].columns = @('minmax(0,', '1fr) 2fr')
  Invoke-Validator $uiScript $uiWhitespaceContract $uiWhitespaceObserved 1 'UI validator rejects layout sequence whitespace collisions'

  $uiCaseMismatch = $uiObserved | ConvertTo-Json -Depth 40 | ConvertFrom-Json
  $uiCaseMismatch.elements[0].id = 'Title'
  Invoke-Validator $uiScript $ui $uiCaseMismatch 1 'UI validator rejects case-sensitive element ID mismatch'

  Write-Host 'Contract validator tests: PASS'
}
finally {
  Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
}
exit 0
