param(
  [Parameter(Mandatory = $true)]
  [string]$ContractPath,
  [Parameter(Mandatory = $true)]
  [string]$ObservedPath
)
$ErrorActionPreference = 'Stop'
$failures = New-Object System.Collections.Generic.List[string]
function Fail($Message) { $failures.Add($Message) }
function Has-Property($Object, [string]$Name) { return $null -ne $Object -and $null -ne $Object.PSObject.Properties[$Name] }
function Compare-StringSet([string]$Name, $Expected, $Actual) {
  $expectedValues = @($Expected | ForEach-Object { [string]$_ } | Sort-Object -Unique)
  $actualValues = @($Actual | ForEach-Object { [string]$_ } | Sort-Object -Unique)
  if (($expectedValues -join '|') -ne ($actualValues -join '|')) { Fail "$Name mismatch: expected [$($expectedValues -join '|')], observed [$($actualValues -join '|')]" }
}
function Compare-Message([string]$Name, $Expected, $Actual) {
  if ($null -eq $Actual) { Fail "Missing observed $Name message"; return }
  $expectedFields = @($Expected.fields)
  $actualFields = @($Actual.fields)
  $expectedNames = @($expectedFields | ForEach-Object { [string]$_.name })
  $actualNames = @($actualFields | ForEach-Object { [string]$_.name })
  foreach ($duplicate in @($expectedNames | Group-Object | Where-Object Count -gt 1)) { Fail "Contract $Name contains duplicate field: $($duplicate.Name)" }
  foreach ($duplicate in @($actualNames | Group-Object | Where-Object Count -gt 1)) { Fail "Observed $Name contains duplicate field: $($duplicate.Name)" }
  @($expectedNames | Where-Object { $_ -notin $actualNames }) | ForEach-Object { Fail "Missing $Name field: $_" }
  @($actualNames | Where-Object { $_ -notin $expectedNames }) | ForEach-Object { Fail "Unexpected $Name field: $_" }
  foreach ($expectedField in $expectedFields) {
    $actualField = @($actualFields | Where-Object { $_.name -eq $expectedField.name }) | Select-Object -First 1
    if (-not $actualField) { continue }
    foreach ($property in @('type', 'nullable', 'required')) {
      if (-not (Has-Property $actualField $property)) { Fail "$Name field [$($expectedField.name)] is missing $property" }
      elseif ([string]$expectedField.$property -cne [string]$actualField.$property) { Fail "$Name field [$($expectedField.name)] $property mismatch: expected [$($expectedField.$property)], observed [$($actualField.$property)]" }
    }
    if (Has-Property $expectedField 'enum') {
      if (-not (Has-Property $actualField 'enum')) { Fail "$Name field [$($expectedField.name)] is missing enum evidence" }
      else { Compare-StringSet "$Name field [$($expectedField.name)] enum" $expectedField.enum $actualField.enum }
    }
  }
}
function Compare-Authorization($Expected, $Actual) {
  if ($null -eq $Actual) { Fail 'Missing observed authorization contract'; return }
  foreach ($property in @('required', 'resource', 'action')) {
    if (Has-Property $Expected $property) {
      if (-not (Has-Property $Actual $property)) { Fail "Authorization is missing $property" }
      elseif ([string]$Expected.$property -cne [string]$Actual.$property) { Fail "Authorization $property mismatch: expected [$($Expected.$property)], observed [$($Actual.$property)]" }
    }
  }
  foreach ($property in @('roles', 'permissions')) {
    if (Has-Property $Expected $property) {
      if (-not (Has-Property $Actual $property)) { Fail "Authorization is missing $property" }
      else { Compare-StringSet "Authorization $property" $Expected.$property $Actual.$property }
    }
  }
}
if (-not (Test-Path -LiteralPath $ContractPath -PathType Leaf)) { Write-Output "FAIL: Contract not found: $ContractPath"; exit 1 }
if (-not (Test-Path -LiteralPath $ObservedPath -PathType Leaf)) { Write-Output "FAIL: Observed evidence not found: $ObservedPath"; exit 1 }
try {
  $contract = Get-Content -LiteralPath $ContractPath -Raw | ConvertFrom-Json
  $observed = Get-Content -LiteralPath $ObservedPath -Raw | ConvertFrom-Json
} catch { Write-Output "FAIL: Invalid contract/evidence JSON: $($_.Exception.Message)"; exit 1 }

if ($null -eq $contract.operation -or $null -eq $observed.operation) { Fail 'Operation contract is missing' }
else {
  foreach ($property in @('name', 'kind', 'method', 'route')) {
    if (Has-Property $contract.operation $property) {
      if (-not (Has-Property $observed.operation $property)) { Fail "Observed operation is missing $property" }
      elseif ([string]$contract.operation.$property -cne [string]$observed.operation.$property) { Fail "Operation $property mismatch: expected [$($contract.operation.$property)], observed [$($observed.operation.$property)]" }
    }
  }
}
Compare-Message 'request' $contract.request $observed.request
Compare-Message 'response' $contract.response $observed.response
$expectedErrors = @($contract.errors)
$observedErrors = @($observed.errors)
$expectedCodes = @($expectedErrors | ForEach-Object { [string]$_.code })
$observedCodes = @($observedErrors | ForEach-Object { [string]$_.code })
foreach ($duplicate in @($expectedCodes | Group-Object | Where-Object Count -gt 1)) { Fail "Contract contains duplicate error code: $($duplicate.Name)" }
foreach ($duplicate in @($observedCodes | Group-Object | Where-Object Count -gt 1)) { Fail "Observed evidence contains duplicate error code: $($duplicate.Name)" }
@($expectedCodes | Where-Object { $_ -notin $observedCodes }) | ForEach-Object { Fail "Missing error contract: $_" }
@($observedCodes | Where-Object { $_ -notin $expectedCodes }) | ForEach-Object { Fail "Unexpected error contract: $_" }
foreach ($expectedError in $expectedErrors) {
  $actualError = @($observedErrors | Where-Object { $_.code -eq $expectedError.code }) | Select-Object -First 1
  if (-not $actualError) { continue }
  foreach ($property in @('httpStatus', 'retryable', 'messagePolicy')) {
    if (Has-Property $expectedError $property) {
      if (-not (Has-Property $actualError $property)) { Fail "Error [$($expectedError.code)] is missing $property" }
      elseif ([string]$expectedError.$property -cne [string]$actualError.$property) { Fail "Error [$($expectedError.code)] $property mismatch: expected [$($expectedError.$property)], observed [$($actualError.$property)]" }
    }
  }
}
if (Has-Property $contract 'authorization') { Compare-Authorization $contract.authorization $observed.authorization }
if (Has-Property $contract 'stateTransition') {
  if (-not (Has-Property $observed 'stateTransition') -or $null -eq $observed.stateTransition) { Fail 'Missing observed stateTransition contract' }
  else {
    foreach ($property in @('current', 'action', 'next', 'idempotent')) {
      if (Has-Property $contract.stateTransition $property) {
        if (-not (Has-Property $observed.stateTransition $property)) { Fail "State transition is missing $property" }
        elseif ([string]$contract.stateTransition.$property -cne [string]$observed.stateTransition.$property) { Fail "State transition $property mismatch: expected [$($contract.stateTransition.$property)], observed [$($observed.stateTransition.$property)]" }
      }
    }
  }
}
$expectedEffects = @($contract.asyncEffects)
$observedEffects = @($observed.asyncEffects)
$expectedEffectNames = @($expectedEffects | ForEach-Object { [string]$_.name })
$observedEffectNames = @($observedEffects | ForEach-Object { [string]$_.name })
foreach ($duplicate in @($expectedEffectNames | Group-Object | Where-Object Count -gt 1)) { Fail "Contract contains duplicate async effect: $($duplicate.Name)" }
foreach ($duplicate in @($observedEffectNames | Group-Object | Where-Object Count -gt 1)) { Fail "Observed evidence contains duplicate async effect: $($duplicate.Name)" }
@($expectedEffectNames | Where-Object { $_ -notin $observedEffectNames }) | ForEach-Object { Fail "Missing async effect: $_" }
@($observedEffectNames | Where-Object { $_ -notin $expectedEffectNames }) | ForEach-Object { Fail "Unexpected async effect: $_" }
foreach ($expectedEffect in $expectedEffects) {
  $actualEffect = @($observedEffects | Where-Object { $_.name -eq $expectedEffect.name }) | Select-Object -First 1
  if (-not $actualEffect) { continue }
  foreach ($property in @('timing', 'retryable', 'idempotent')) {
    if (Has-Property $expectedEffect $property) {
      if (-not (Has-Property $actualEffect $property)) { Fail "Async effect [$($expectedEffect.name)] is missing $property" }
      elseif ([string]$expectedEffect.$property -cne [string]$actualEffect.$property) { Fail "Async effect [$($expectedEffect.name)] $property mismatch: expected [$($expectedEffect.$property)], observed [$($actualEffect.$property)]" }
    }
  }
}
if ($failures.Count -gt 0) { Write-Output 'Cross-Layer Contract Validation: FAIL'; $failures | ForEach-Object { Write-Output "- $_" }; exit 1 }
Write-Output 'Cross-Layer Contract Validation: PASS'
Write-Output "Request fields: $(@($contract.request.fields).Count)"
Write-Output "Response fields: $(@($contract.response.fields).Count)"
Write-Output "Errors: $($expectedErrors.Count)"
Write-Output "Async effects: $($expectedEffects.Count)"
exit 0
