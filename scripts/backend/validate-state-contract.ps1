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
if (-not (Test-Path -LiteralPath $ContractPath -PathType Leaf)) { Write-Output "FAIL: Contract not found: $ContractPath"; exit 1 }
if (-not (Test-Path -LiteralPath $ObservedPath -PathType Leaf)) { Write-Output "FAIL: Observed evidence not found: $ObservedPath"; exit 1 }
try { $contract = Get-Content -LiteralPath $ContractPath -Raw | ConvertFrom-Json; $observed = Get-Content -LiteralPath $ObservedPath -Raw | ConvertFrom-Json }
catch { Write-Output "FAIL: Invalid contract/evidence JSON: $($_.Exception.Message)"; exit 1 }
$states = @($contract.states | ForEach-Object { [string]$_ })
foreach ($duplicate in @($states | Group-Object -CaseSensitive | Where-Object Count -gt 1)) { Fail "Contract contains duplicate state: $($duplicate.Name)" }
$expectedTransitions = @($contract.transitions)
$observedTransitions = @($observed.transitions)
$expectedKeys = @()
$observedKeys = @()
foreach ($expected in $expectedTransitions) {
  $currentState = [string]$expected.current
  $actionName = [string]$expected.action
  $key = "$($currentState.Length):$currentState$($actionName.Length):$actionName"
  $expectedKeys += $key
  if ($states.Count -gt 0 -and $currentState -cnotin $states) { Fail "Transition references unknown current state: $($expected.current)" }
  if ($null -ne $expected.next -and $states.Count -gt 0 -and [string]$expected.next -cnotin $states) { Fail "Transition references unknown next state: $($expected.next)" }
  $matches = @($observedTransitions | Where-Object { $_.current -ceq $expected.current -and $_.action -ceq $expected.action })
  if ($matches.Count -eq 0) { Fail "Missing transition evidence: $($expected.current) + $($expected.action)"; continue }
  if ($matches.Count -gt 1) { Fail "Duplicate observed transition: $($expected.current) + $($expected.action)"; continue }
  $actual = $matches[0]
  if ($expected.allowed -isnot [bool]) { Fail "Contract allowed must be Boolean: $($expected.current) + $($expected.action)" }
  if (-not (Has-Property $actual 'allowed') -or $actual.allowed -isnot [bool]) { Fail "Observed allowed must be Boolean: $($expected.current) + $($expected.action)" }
  elseif ($actual.allowed -ne $expected.allowed) { Fail "Allowed mismatch: $($expected.current) + $($expected.action): expected [$($expected.allowed)], observed [$($actual.allowed)]" }
  foreach ($property in @('next', 'idempotent')) {
    if (Has-Property $expected $property) {
      if (-not (Has-Property $actual $property)) { Fail "Transition $($expected.current) + $($expected.action) is missing $property" }
      elseif ([string]$expected.$property -cne [string]$actual.$property) { Fail "Transition $($expected.current) + $($expected.action) $property mismatch: expected [$($expected.$property)], observed [$($actual.$property)]" }
    }
  }
  if (Has-Property $expected 'sideEffects') {
    if (-not (Has-Property $actual 'sideEffects')) { Fail "Transition $($expected.current) + $($expected.action) is missing sideEffects" }
    else { Compare-StringSet "Transition $($expected.current) + $($expected.action) sideEffects" $expected.sideEffects $actual.sideEffects }
  }
  if (Has-Property $expected 'authorization') {
    if (-not (Has-Property $actual 'authorization')) { Fail "Transition $($expected.current) + $($expected.action) is missing authorization" }
    else {
      if (Has-Property $expected.authorization 'required') {
        if (-not (Has-Property $actual.authorization 'required') -or $actual.authorization.required -isnot [bool]) { Fail "Transition $($expected.current) + $($expected.action) authorization required must be Boolean" }
        elseif ($expected.authorization.required -ne $actual.authorization.required) { Fail "Transition $($expected.current) + $($expected.action) authorization required mismatch" }
      }
      foreach ($property in @('roles', 'permissions')) {
        if (Has-Property $expected.authorization $property) {
          if (-not (Has-Property $actual.authorization $property)) { Fail "Transition $($expected.current) + $($expected.action) authorization is missing $property" }
          else { Compare-StringSet "Transition $($expected.current) + $($expected.action) authorization $property" $expected.authorization.$property $actual.authorization.$property }
        }
      }
    }
  }
}
foreach ($actual in $observedTransitions) {
  $currentState = [string]$actual.current
  $actionName = [string]$actual.action
  $observedKeys += "$($currentState.Length):$currentState$($actionName.Length):$actionName"
}
foreach ($extra in @($observedKeys | Where-Object { $_ -cnotin $expectedKeys })) { Fail "Unexpected observed transition: $extra" }
foreach ($duplicate in @($expectedKeys | Group-Object -CaseSensitive | Where-Object Count -gt 1)) { Fail "Contract contains duplicate transition: $($duplicate.Name)" }
if (Has-Property $observed 'states') { Compare-StringSet 'States' $states $observed.states }
if ($failures.Count -gt 0) { Write-Output 'Backend State Validation: FAIL'; $failures | ForEach-Object { Write-Output "- $_" }; exit 1 }
Write-Output 'Backend State Validation: PASS'
Write-Output "Transitions checked: $($expectedTransitions.Count)"
exit 0
