[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$root = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\..'))
$temp = Join-Path ([System.IO.Path]::GetTempPath()) ("cursor-contract-tests-" + [guid]::NewGuid().ToString('N'))
$pwsh = Join-Path $PSHOME 'pwsh'
New-Item -ItemType Directory -Path $temp -Force | Out-Null
function Write-JsonFixture([string]$Path, $Value) {
  $json = ConvertTo-Json -InputObject $Value -Depth 30
  [System.IO.File]::WriteAllText($Path, $json, [System.Text.UTF8Encoding]::new($false))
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
try {
  $crossScript = Join-Path $root 'scripts\cross-layer\validate-contract.ps1'
  $backendScript = Join-Path $root 'scripts\backend\validate-state-contract.ps1'
  $uiScript = Join-Path $root 'scripts\ui\validate-design-contract.ps1'
  $cross = [ordered]@{
    version = '1'
    operation = @{ name = 'listItems'; kind = 'REST'; method = 'GET'; route = '/items' }
    request = @{ fields = @(@{ name = 'status'; type = 'string'; nullable = $false; required = $true; enum = @('OPEN', 'CLOSED') }) }
    response = @{ fields = @(@{ name = 'items'; type = 'Item[]'; nullable = $false; required = $true }) }
    errors = @(@{ code = 'NOT_FOUND'; httpStatus = 404; retryable = $false; messagePolicy = 'safe' })
    authorization = @{ required = $true; roles = @('ADMIN'); permissions = @('items.read') }
    stateTransition = @{ current = 'OPEN'; action = 'close'; next = 'CLOSED'; idempotent = $false }
    asyncEffects = @(@{ name = 'audit'; timing = 'afterCommit'; retryable = $true; idempotent = $true })
  }
  $crossObserved = $cross | ConvertTo-Json -Depth 30 | ConvertFrom-Json
  Invoke-Validator $crossScript $cross $crossObserved 0 'cross-layer validator accepts matching evidence'
  $crossMissingState = $crossObserved | ConvertTo-Json -Depth 30 | ConvertFrom-Json
  $crossMissingState.PSObject.Properties.Remove('stateTransition')
  Invoke-Validator $crossScript $cross $crossMissingState 1 'cross-layer validator rejects missing state transition'
  $crossWrongOperation = $crossObserved | ConvertTo-Json -Depth 30 | ConvertFrom-Json
  $crossWrongOperation.operation.kind = 'GraphQL'
  Invoke-Validator $crossScript $cross $crossWrongOperation 1 'cross-layer validator rejects operation kind mismatch'
  $crossWrongEffect = $crossObserved | ConvertTo-Json -Depth 30 | ConvertFrom-Json
  $crossWrongEffect.asyncEffects[0].timing = 'async'
  Invoke-Validator $crossScript $cross $crossWrongEffect 1 'cross-layer validator rejects async timing mismatch'

  $backend = [ordered]@{
    version = '1'
    states = @('DRAFT', 'APPROVED')
    transitions = @(@{
      current = 'DRAFT'; action = 'approve'; allowed = $true; next = 'APPROVED'; idempotent = $false
      sideEffects = @('audit')
      authorization = @{ required = $true; roles = @('ADMIN'); permissions = @('item.approve') }
    })
  }
  $backendObserved = $backend | ConvertTo-Json -Depth 30 | ConvertFrom-Json
  Invoke-Validator $backendScript $backend $backendObserved 0 'backend state validator accepts matching evidence'
  $backendStringBool = $backendObserved | ConvertTo-Json -Depth 30 | ConvertFrom-Json
  $backendStringBool.transitions[0].allowed = 'false'
  Invoke-Validator $backendScript $backend $backendStringBool 1 'backend state validator rejects string booleans'
  $backendDuplicate = $backendObserved | ConvertTo-Json -Depth 30 | ConvertFrom-Json
  $backendDuplicate.transitions += $backendDuplicate.transitions[0]
  Invoke-Validator $backendScript $backend $backendDuplicate 1 'backend state validator rejects duplicate transitions'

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
  $uiObserved = $ui | ConvertTo-Json -Depth 30 | ConvertFrom-Json
  Invoke-Validator $uiScript $ui $uiObserved 0 'UI validator accepts matching design evidence'
  $uiExtraContainer = $uiObserved | ConvertTo-Json -Depth 30 | ConvertFrom-Json
  $uiExtraContainer.layout.containers += @{ id = 'unrequested'; display = 'block' }
  Invoke-Validator $uiScript $ui $uiExtraContainer 1 'UI validator rejects extra layout containers'
  $uiWrongRow = $uiObserved | ConvertTo-Json -Depth 30 | ConvertFrom-Json
  $uiWrongRow.elements[1].row = 2
  Invoke-Validator $uiScript $ui $uiWrongRow 1 'UI validator rejects same-row invariant violations'
  Write-Host 'Contract validator tests: PASS'
} finally {
  Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
}
exit 0
