param(
  [Parameter(Mandatory = $true)]
  [string]$ContractPath,
  [Parameter(Mandatory = $true)]
  [string]$ObservedPath
)
$ErrorActionPreference = 'Stop'
$failures = New-Object System.Collections.Generic.List[string]

function Fail([string]$Message) { $failures.Add($Message) }
function Has-Property($Object, [string]$Name) {
  return $null -ne $Object -and $null -ne $Object.PSObject.Properties[$Name]
}

function Normalize-JsonValue($Value) {
  if ($null -eq $Value) { return $null }

  if ($Value -is [System.Management.Automation.PSCustomObject]) {
    $normalized = [ordered]@{}
    foreach ($property in @($Value.PSObject.Properties | Sort-Object -Property Name -CaseSensitive)) {
      $normalized[$property.Name] = Normalize-JsonValue $property.Value
    }
    return $normalized
  }

  if ($Value -is [System.Collections.IDictionary]) {
    $normalized = [ordered]@{}
    foreach ($key in @($Value.Keys | Sort-Object)) {
      $normalized[[string]$key] = Normalize-JsonValue $Value[$key]
    }
    return $normalized
  }

  if ($Value -is [System.Collections.IEnumerable] -and $Value -isnot [string]) {
    $items = [System.Collections.Generic.List[object]]::new()
    foreach ($item in $Value) { $items.Add((Normalize-JsonValue $item)) }
    return ,($items.ToArray())
  }

  return $Value
}

function Get-CanonicalJson($Value) {
  $normalized = Normalize-JsonValue $Value
  return ConvertTo-Json -InputObject $normalized -Depth 100 -Compress
}

function Compare-Metadata([string]$Name, $Expected, $Actual) {
  $expectedHas = Has-Property $Expected 'metadata'
  $actualHas = Has-Property $Actual 'metadata'

  if ($expectedHas -ne $actualHas) {
    Fail "$Name metadata presence mismatch: expected [$expectedHas], observed [$actualHas]"
    return
  }

  if ($expectedHas) {
    $expectedJson = Get-CanonicalJson $Expected.metadata
    $actualJson = Get-CanonicalJson $Actual.metadata
    if ($expectedJson -cne $actualJson) {
      Fail "$Name metadata mismatch: expected [$expectedJson], observed [$actualJson]"
    }
  }
}

function Compare-StringSet([string]$Name, $Expected, $Actual) {
  $expectedSet = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal)
  $actualSet = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal)
  foreach ($value in @($Expected)) { [void]$expectedSet.Add([string]$value) }
  foreach ($value in @($Actual)) { [void]$actualSet.Add([string]$value) }

  if (-not $expectedSet.SetEquals($actualSet)) {
    $expectedJson = ConvertTo-Json -InputObject @($Expected) -Depth 10 -Compress
    $actualJson = ConvertTo-Json -InputObject @($Actual) -Depth 10 -Compress
    Fail "$Name mismatch: expected set [$expectedJson], observed set [$actualJson]"
  }
}

function Compare-Message([string]$Name, $Expected, $Actual) {
  if ($null -eq $Expected -or $null -eq $Actual) {
    Fail "Missing $Name message"
    return
  }

  Compare-Metadata "$Name message" $Expected $Actual

  if (-not (Has-Property $Expected 'fields') -or -not (Has-Property $Actual 'fields')) {
    Fail "$Name message is missing fields"
    return
  }

  $expectedFields = @($Expected.fields)
  $actualFields = @($Actual.fields)
  $expectedNames = @($expectedFields | ForEach-Object { [string]$_.name })
  $actualNames = @($actualFields | ForEach-Object { [string]$_.name })

  foreach ($duplicate in @($expectedNames | Group-Object -CaseSensitive | Where-Object Count -gt 1)) {
    Fail "Contract $Name contains duplicate field: $($duplicate.Name)"
  }
  foreach ($duplicate in @($actualNames | Group-Object -CaseSensitive | Where-Object Count -gt 1)) {
    Fail "Observed $Name contains duplicate field: $($duplicate.Name)"
  }

  @($expectedNames | Where-Object { $_ -cnotin $actualNames }) | ForEach-Object { Fail "Missing $Name field: $_" }
  @($actualNames | Where-Object { $_ -cnotin $expectedNames }) | ForEach-Object { Fail "Unexpected $Name field: $_" }

  foreach ($expectedField in $expectedFields) {
    $actualField = @($actualFields | Where-Object { $_.name -ceq $expectedField.name }) | Select-Object -First 1
    if (-not $actualField) { continue }

    foreach ($property in @('type', 'nullable', 'required')) {
      if (-not (Has-Property $actualField $property)) {
        Fail "$Name field [$($expectedField.name)] is missing $property"
      }
      elseif ([string]$expectedField.$property -cne [string]$actualField.$property) {
        Fail "$Name field [$($expectedField.name)] $property mismatch: expected [$($expectedField.$property)], observed [$($actualField.$property)]"
      }
    }

    $expectedEnum = Has-Property $expectedField 'enum'
    $actualEnum = Has-Property $actualField 'enum'
    if ($expectedEnum -ne $actualEnum) {
      Fail "$Name field [$($expectedField.name)] enum presence mismatch"
    }
    elseif ($expectedEnum) {
      Compare-StringSet "$Name field [$($expectedField.name)] enum" $expectedField.enum $actualField.enum
    }

    Compare-Metadata "$Name field [$($expectedField.name)]" $expectedField $actualField
  }
}

function Resolve-MessageKey([string]$Direction, $Object, [string]$Primary, [string]$Legacy) {
  $hasPrimary = Has-Property $Object $Primary
  $hasLegacy = Has-Property $Object $Legacy

  if ($hasPrimary -and $hasLegacy) {
    Fail "Operation defines both [$Primary] and legacy alias [$Legacy]; use only one."
    return $Primary
  }
  if ($hasPrimary) { return $Primary }
  if ($hasLegacy) { return $Legacy }
  return $null
}

function Compare-MessagesByDirection(
  [string]$Direction,
  $ExpectedOperation,
  $ActualOperation,
  [string]$Primary,
  [string]$Legacy
) {
  $expectedKey = Resolve-MessageKey $Direction $ExpectedOperation $Primary $Legacy
  $actualKey = Resolve-MessageKey $Direction $ActualOperation $Primary $Legacy

  if (($null -eq $expectedKey) -ne ($null -eq $actualKey)) {
    Fail "$Direction presence mismatch: expected [$expectedKey], observed [$actualKey]"
    return
  }
  if ($null -eq $expectedKey) { return }

  Compare-Message $Direction $ExpectedOperation.$expectedKey $ActualOperation.$actualKey
}

function Compare-Authorization($Expected, $Actual) {
  if ($null -eq $Actual) { Fail 'Missing observed authorization contract'; return }

  foreach ($property in @('required', 'resource', 'action')) {
    if (Has-Property $Expected $property) {
      if (-not (Has-Property $Actual $property)) { Fail "Authorization is missing $property" }
      elseif ([string]$Expected.$property -cne [string]$Actual.$property) {
        Fail "Authorization $property mismatch: expected [$($Expected.$property)], observed [$($Actual.$property)]"
      }
    }
  }

  foreach ($property in @('roles', 'permissions')) {
    if (Has-Property $Expected $property) {
      if (-not (Has-Property $Actual $property)) { Fail "Authorization is missing $property" }
      else { Compare-StringSet "Authorization $property" $Expected.$property $Actual.$property }
    }
  }
}

if (-not (Test-Path -LiteralPath $ContractPath -PathType Leaf)) {
  Write-Output "FAIL: Contract not found: $ContractPath"
  exit 1
}
if (-not (Test-Path -LiteralPath $ObservedPath -PathType Leaf)) {
  Write-Output "FAIL: Observed evidence not found: $ObservedPath"
  exit 1
}

try {
  $contract = Get-Content -LiteralPath $ContractPath -Raw | ConvertFrom-Json
  $observed = Get-Content -LiteralPath $ObservedPath -Raw | ConvertFrom-Json
}
catch {
  Write-Output "FAIL: Invalid contract/evidence JSON: $($_.Exception.Message)"
  exit 1
}

foreach ($property in @('version')) {
  if (-not (Has-Property $contract $property) -or -not (Has-Property $observed $property)) {
    Fail "Contract document is missing $property"
  }
  elseif ([string]$contract.$property -cne [string]$observed.$property) {
    Fail "Contract document $property mismatch: expected [$($contract.$property)], observed [$($observed.$property)]"
  }
}

if ($null -eq $contract.operation -or $null -eq $observed.operation) {
  Fail 'Operation contract is missing'
}
else {
  foreach ($property in @('name', 'kind', 'method', 'route', 'version')) {
    $expectedHas = Has-Property $contract.operation $property
    $actualHas = Has-Property $observed.operation $property

    if ($expectedHas -ne $actualHas) {
      Fail "Operation $property presence mismatch: expected [$expectedHas], observed [$actualHas]"
    }
    elseif ($expectedHas -and [string]$contract.operation.$property -cne [string]$observed.operation.$property) {
      Fail "Operation $property mismatch: expected [$($contract.operation.$property)], observed [$($observed.operation.$property)]"
    }
  }
  Compare-Metadata 'Operation' $contract.operation $observed.operation
}

Compare-MessagesByDirection 'input' $contract $observed 'input' 'request'
Compare-MessagesByDirection 'output' $contract $observed 'output' 'response'

$expectedHasErrors = Has-Property $contract 'errors'
$actualHasErrors = Has-Property $observed 'errors'
$expectedErrors = if ($expectedHasErrors) { @($contract.errors) } else { @() }
$observedErrors = if ($actualHasErrors) { @($observed.errors) } else { @() }

if (($expectedErrors.Count -gt 0) -and -not $actualHasErrors) {
  Fail 'Observed errors are missing'
}
if (($observedErrors.Count -gt 0) -and -not $expectedHasErrors) {
  Fail 'Unexpected observed error contracts'
}

$expectedCodes = @($expectedErrors | ForEach-Object { [string]$_.code })
$observedCodes = @($observedErrors | ForEach-Object { [string]$_.code })
foreach ($duplicate in @($expectedCodes | Group-Object -CaseSensitive | Where-Object Count -gt 1)) {
  Fail "Contract contains duplicate error code: $($duplicate.Name)"
}
foreach ($duplicate in @($observedCodes | Group-Object -CaseSensitive | Where-Object Count -gt 1)) {
  Fail "Observed evidence contains duplicate error code: $($duplicate.Name)"
}
@($expectedCodes | Where-Object { $_ -cnotin $observedCodes }) | ForEach-Object { Fail "Missing error contract: $_" }
@($observedCodes | Where-Object { $_ -cnotin $expectedCodes }) | ForEach-Object { Fail "Unexpected error contract: $_" }

foreach ($expectedError in $expectedErrors) {
  $actualError = @($observedErrors | Where-Object { $_.code -ceq $expectedError.code }) | Select-Object -First 1
  if (-not $actualError) { continue }

  foreach ($property in @('httpStatus', 'retryable', 'messagePolicy')) {
    $expectedHas = Has-Property $expectedError $property
    $actualHas = Has-Property $actualError $property
    if ($expectedHas -ne $actualHas) {
      Fail "Error [$($expectedError.code)] $property presence mismatch"
    }
    elseif ($expectedHas -and [string]$expectedError.$property -cne [string]$actualError.$property) {
      Fail "Error [$($expectedError.code)] $property mismatch: expected [$($expectedError.$property)], observed [$($actualError.$property)]"
    }
  }
  Compare-Metadata "Error [$($expectedError.code)]" $expectedError $actualError
}

$expectedHasAuthorization = Has-Property $contract 'authorization'
$actualHasAuthorization = Has-Property $observed 'authorization'
if ($expectedHasAuthorization -ne $actualHasAuthorization) {
  Fail "Authorization contract presence mismatch: expected [$expectedHasAuthorization], observed [$actualHasAuthorization]"
}
elseif ($expectedHasAuthorization) {
  Compare-Authorization $contract.authorization $observed.authorization
}

$expectedHasState = Has-Property $contract 'stateTransition'
$actualHasState = Has-Property $observed 'stateTransition'
if ($expectedHasState -ne $actualHasState) {
  Fail "State transition presence mismatch: expected [$expectedHasState], observed [$actualHasState]"
}
elseif ($expectedHasState) {
  foreach ($property in @('current', 'action', 'next', 'idempotent')) {
    $expectedHas = Has-Property $contract.stateTransition $property
    $actualHas = Has-Property $observed.stateTransition $property
    if ($expectedHas -ne $actualHas) {
      Fail "State transition $property presence mismatch"
    }
    elseif ($expectedHas -and [string]$contract.stateTransition.$property -cne [string]$observed.stateTransition.$property) {
      Fail "State transition $property mismatch: expected [$($contract.stateTransition.$property)], observed [$($observed.stateTransition.$property)]"
    }
  }
}

$expectedEffects = if (Has-Property $contract 'asyncEffects') { @($contract.asyncEffects) } else { @() }
$observedEffects = if (Has-Property $observed 'asyncEffects') { @($observed.asyncEffects) } else { @() }
$expectedEffectNames = @($expectedEffects | ForEach-Object { [string]$_.name })
$observedEffectNames = @($observedEffects | ForEach-Object { [string]$_.name })

foreach ($duplicate in @($expectedEffectNames | Group-Object -CaseSensitive | Where-Object Count -gt 1)) {
  Fail "Contract contains duplicate async effect: $($duplicate.Name)"
}
foreach ($duplicate in @($observedEffectNames | Group-Object -CaseSensitive | Where-Object Count -gt 1)) {
  Fail "Observed evidence contains duplicate async effect: $($duplicate.Name)"
}
@($expectedEffectNames | Where-Object { $_ -cnotin $observedEffectNames }) | ForEach-Object { Fail "Missing async effect: $_" }
@($observedEffectNames | Where-Object { $_ -cnotin $expectedEffectNames }) | ForEach-Object { Fail "Unexpected async effect: $_" }

foreach ($expectedEffect in $expectedEffects) {
  $actualEffect = @($observedEffects | Where-Object { $_.name -ceq $expectedEffect.name }) | Select-Object -First 1
  if (-not $actualEffect) { continue }

  foreach ($property in @('timing', 'retryable', 'idempotent')) {
    $expectedHas = Has-Property $expectedEffect $property
    $actualHas = Has-Property $actualEffect $property
    if ($expectedHas -ne $actualHas) {
      Fail "Async effect [$($expectedEffect.name)] $property presence mismatch"
    }
    elseif ($expectedHas -and [string]$expectedEffect.$property -cne [string]$actualEffect.$property) {
      Fail "Async effect [$($expectedEffect.name)] $property mismatch: expected [$($expectedEffect.$property)], observed [$($actualEffect.$property)]"
    }
  }
  Compare-Metadata "Async effect [$($expectedEffect.name)]" $expectedEffect $actualEffect
}

if (Has-Property $contract 'metadata' -or Has-Property $observed 'metadata') {
  Compare-Metadata 'Contract document' $contract $observed
}

if ($failures.Count -gt 0) {
  Write-Output 'Integration Boundary Contract Validation: FAIL'
  $failures | ForEach-Object { Write-Output "- $_" }
  exit 1
}

$inputKey = Resolve-MessageKey 'input' $contract 'input' 'request'
$outputKey = Resolve-MessageKey 'output' $contract 'output' 'response'
$inputCount = if ($null -ne $inputKey) { @($contract.$inputKey.fields).Count } else { 0 }
$outputCount = if ($null -ne $outputKey) { @($contract.$outputKey.fields).Count } else { 0 }
Write-Output 'Integration Boundary Contract Validation: PASS'
Write-Output "Input fields: $inputCount"
Write-Output "Output fields: $outputCount"
Write-Output "Errors: $($expectedErrors.Count)"
Write-Output "Async effects: $($expectedEffects.Count)"
exit 0
