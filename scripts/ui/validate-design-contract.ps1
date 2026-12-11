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
function Compare-StringSequence([string]$Name, $Expected, $Actual) {
  $expectedJson = ConvertTo-Json -InputObject @($Expected) -Depth 10 -Compress
  $actualJson = ConvertTo-Json -InputObject @($Actual) -Depth 10 -Compress
  if ($expectedJson -cne $actualJson) {
    Fail "$Name mismatch: expected [$expectedJson], observed [$actualJson]"
  }
}
if (-not (Test-Path -LiteralPath $ContractPath -PathType Leaf)) { Write-Output "FAIL: Contract not found: $ContractPath"; exit 1 }
if (-not (Test-Path -LiteralPath $ObservedPath -PathType Leaf)) { Write-Output "FAIL: Observed evidence not found: $ObservedPath"; exit 1 }
try { $contract = Get-Content -LiteralPath $ContractPath -Raw | ConvertFrom-Json; $observed = Get-Content -LiteralPath $ObservedPath -Raw | ConvertFrom-Json }
catch { Write-Output "FAIL: Invalid contract/evidence JSON: $($_.Exception.Message)"; exit 1 }
if ([string]::IsNullOrWhiteSpace([string]$contract.version)) { Fail 'Contract version is missing' }
if (-not (Has-Property $contract 'viewport') -or [double]$contract.viewport.width -le 0 -or [double]$contract.viewport.height -le 0) { Fail 'Reference viewport must have positive width and height' }
$expectedElements = @($contract.elements)
$observedElements = @($observed.elements)
$expectedIds = @($expectedElements | ForEach-Object { [string]$_.id })
$observedIds = @($observedElements | ForEach-Object { [string]$_.id })
foreach ($duplicate in @($expectedIds | Group-Object -CaseSensitive | Where-Object Count -gt 1)) { Fail "Contract contains duplicate element id: $($duplicate.Name)" }
foreach ($duplicate in @($observedIds | Group-Object -CaseSensitive | Where-Object Count -gt 1)) { Fail "Observed evidence contains duplicate element id: $($duplicate.Name)" }
@($expectedIds | Where-Object { $_ -cnotin $observedIds }) | ForEach-Object { Fail "Missing element: $_" }
@($observedIds | Where-Object { $_ -cnotin $expectedIds }) | ForEach-Object { Fail "Unexpected element: $_" }
foreach ($expected in $expectedElements) {
  $actual = @($observedElements | Where-Object { $_.id -ceq $expected.id }) | Select-Object -First 1
  if (-not $actual) { continue }
  foreach ($property in @('type', 'order', 'parent', 'required', 'visible', 'row', 'column', 'columnSpan', 'rowSpan')) {
    if (Has-Property $expected $property) {
      if (-not (Has-Property $actual $property)) { Fail "Element $($expected.id) is missing evidence [$property]" }
      elseif ([string]$expected.$property -cne [string]$actual.$property) { Fail "Element $($expected.id) [$property] mismatch: expected [$($expected.$property)], observed [$($actual.$property)]" }
    }
  }
}
$expectedContainers = @($contract.layout.containers)
$observedContainers = @($observed.layout.containers)
$expectedContainerIds = @($expectedContainers | ForEach-Object { [string]$_.id })
$observedContainerIds = @($observedContainers | ForEach-Object { [string]$_.id })
foreach ($duplicate in @($expectedContainerIds | Group-Object -CaseSensitive | Where-Object Count -gt 1)) { Fail "Contract contains duplicate layout container id: $($duplicate.Name)" }
foreach ($duplicate in @($observedContainerIds | Group-Object -CaseSensitive | Where-Object Count -gt 1)) { Fail "Observed evidence contains duplicate layout container id: $($duplicate.Name)" }
@($expectedContainerIds | Where-Object { $_ -cnotin $observedContainerIds }) | ForEach-Object { Fail "Missing layout container: $_" }
@($observedContainerIds | Where-Object { $_ -cnotin $expectedContainerIds }) | ForEach-Object { Fail "Unexpected layout container: $_" }
foreach ($container in $expectedContainers) {
  $actualContainer = @($observedContainers | Where-Object { $_.id -ceq $container.id }) | Select-Object -First 1
  if (-not $actualContainer) { continue }
  if ([string]$container.display -cne [string]$actualContainer.display) { Fail "Layout display mismatch for $($container.id): expected [$($container.display)], observed [$($actualContainer.display)]" }
  foreach ($property in @('columns', 'rows', 'expectedItemOrder')) {
    if (Has-Property $container $property) {
      if (-not (Has-Property $actualContainer $property)) { Fail "Layout container $($container.id) is missing [$property] evidence" }
      else { Compare-StringSequence "Layout $property for $($container.id)" $container.$property $actualContainer.$property }
    }
  }
  foreach ($group in @($container.sameRowGroups)) {
    $groupIds = @($group | ForEach-Object { [string]$_ })
    foreach ($duplicate in @($groupIds | Group-Object -CaseSensitive | Where-Object Count -gt 1)) { Fail "sameRowGroups for $($container.id) contains duplicate element: $($duplicate.Name)" }
    foreach ($id in $groupIds) { if ($id -cnotin $expectedIds) { Fail "sameRowGroups for $($container.id) references unknown element: $id" } }
    $rows = @(
      foreach ($id in $groupIds) {
        $item = @($observedElements | Where-Object { $_.id -ceq $id }) | Select-Object -First 1
        if (-not $item) { Fail "Missing observed element $id in same-row group [$($groupIds -join ', ')]"; continue }
        if (-not (Has-Property $item 'row')) { Fail "Missing row evidence for element $id in same-row group [$($groupIds -join ', ')]"; continue }
        [string]$item.row
      }
    ) | Sort-Object -Unique
    if ($rows.Count -gt 1) { Fail "Same-row invariant violated: [$($groupIds -join ', ')] spans rows [$($rows -join ', ')]" }
  }
}
if ($failures.Count -gt 0) { Write-Output 'UI Design Validation: FAIL'; $failures | ForEach-Object { Write-Output "- $_" }; exit 1 }
Write-Output 'UI Design Validation: PASS'
Write-Output "Elements: $($expectedElements.Count) expected / $($observedElements.Count) observed"
Write-Output "Layout containers: $($expectedContainers.Count) expected / $($observedContainers.Count) observed"
Write-Output "Reference viewport: $($contract.viewport.width)x$($contract.viewport.height)"
exit 0
