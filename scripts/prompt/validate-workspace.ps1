[CmdletBinding()]
param(
  [string]$Root = (Join-Path $PSScriptRoot '..\..')
)

$ErrorActionPreference = 'Stop'
$rootPath = [System.IO.Path]::GetFullPath($Root)
$promptPath = Join-Path $rootPath 'prompts'
$skillsPath = Join-Path $rootPath 'skills'
$errors = New-Object System.Collections.Generic.List[string]
$warnings = New-Object System.Collections.Generic.List[string]

function Assert-PathExists {
  param([string]$Path, [string]$Label)
  if (-not (Test-Path -LiteralPath $Path)) {
    $errors.Add('Missing ' + $Label + ': ' + $Path)
  }
}

# Required workflow files, execution hooks, reviewer agents, contracts, and validators.
$requiredPaths = @(
  'AGENTS.md'
  'hooks.json'
  'hooks/plan-stop-gate.mjs'
  'agents/spec-scope-reviewer.md'
  'agents/defect-regression-reviewer.md'
  'prompts/frontend.md'
  'prompts/backend.md'
  'prompts/backend-node.md'
  'prompts/reference-crosscheck.md'
  'prompts/review-output-baseline.md'
  'prompts/autonomous-execution.md'
  'prompts/context-management.md'
  'prompts/skill-routing.md'
  'docs/skill-upstream-lock.json'
  'prompts/security-baseline.md'
  'prompts/testing.md'
  'prompts/project-init.md'
  'prompts/project-init-fe.md'
  'prompts/project-init-be.md'
  'prompts/project-init-split.md'
  'prompts/project-init-contract.md'
  'prompts/ui-design-plan.md'
  'prompts/ui-design-to-code.md'
  'prompts/frontend-vercel-skills.md'
  'scripts/plan-state.mjs'
  'scripts/tests/plan-state.test.mjs'
  'skills/ui-design-validator/SKILL.md'
  'skills/ui-interaction-contract/SKILL.md'
  'skills/cross-layer-contract/SKILL.md'
  'skills/backend-contract-validation/SKILL.md'
  'skills/backend-state-transition/SKILL.md'
  'contracts/ui-design-contract.schema.json'
  'contracts/cross-layer-contract.schema.json'
  'scripts/ui/validate-design-contract.ps1'
  'scripts/cross-layer/validate-contract.ps1'
  'scripts/backend/validate-state-contract.ps1'
)

foreach ($relative in $requiredPaths) {
  Assert-PathExists (Join-Path $rootPath $relative) $relative
}

# Validate JSON configuration and bounded hook settings.
$hooksConfigPath = Join-Path $rootPath 'hooks.json'
if (Test-Path -LiteralPath $hooksConfigPath) {
  try {
    $hooksConfig = Get-Content -LiteralPath $hooksConfigPath -Raw | ConvertFrom-Json
    if ($hooksConfig.version -ne 1) {
      $errors.Add('hooks.json must declare version: 1')
    }
    $stopHooks = @($hooksConfig.hooks.stop)
    $hasPlanStopHook = @($stopHooks | Where-Object {
      $_.command -like '*plan-stop-gate.mjs*' -and $_.loop_limit -eq 6
    }).Count -gt 0
    if (-not $hasPlanStopHook) {
      $errors.Add('hooks.json must configure plan-stop-gate.mjs with loop_limit: 6')
    }
  } catch {
    $errors.Add("Invalid hooks.json: $($_.Exception.Message)")
  }
}

# Runtime plan state is local and hooks.json must remain tracked.
$gitignorePath = Join-Path $rootPath '.gitignore'
if (Test-Path -LiteralPath $gitignorePath) {
  $gitignore = Get-Content -LiteralPath $gitignorePath -Raw
  if ($gitignore -match '(?m)^hooks\.json\s*$') {
    $errors.Add('.gitignore must not ignore hooks.json; Cursor project hooks must be tracked')
  }
  if ($gitignore -notmatch '(?m)^/runtime/\s*$') {
    $errors.Add('.gitignore must ignore the workspace-root /runtime/ state directory')
  }
}

# Validate plan checklist, cycle limit, read-only reviewers, and plan-state commands.
$autonomousPath = Join-Path $promptPath 'autonomous-execution.md'
if (Test-Path -LiteralPath $autonomousPath) {
  $autonomous = Get-Content -LiteralPath $autonomousPath -Raw
  foreach ($id in 1..12) {
    $todoId = 'T' + $id.ToString('00')
    $todoPattern = [regex]::Escape("[$todoId]")
    if ($autonomous -notmatch $todoPattern) {
      $errors.Add("autonomous-execution.md missing required TODO $todoId")
    }
  }
  if ($autonomous -notmatch '3 review/fix/test cycles') {
    $errors.Add('autonomous-execution.md must enforce the 3-cycle review/fix/test ceiling')
  }
}

foreach ($reviewer in @('spec-scope-reviewer.md', 'defect-regression-reviewer.md')) {
  $reviewerPath = Join-Path (Join-Path $rootPath 'agents') $reviewer
  if (Test-Path -LiteralPath $reviewerPath) {
    $reviewerText = Get-Content -LiteralPath $reviewerPath -Raw
    if ($reviewerText -notmatch '(?m)^readonly:\s*true\s*$') {
      $errors.Add("Reviewer subagent must be read-only: $reviewer")
    }
  }
}

$planStatePath = Join-Path $rootPath 'scripts/plan-state.mjs'
if (Test-Path -LiteralPath $planStatePath) {
  $planState = Get-Content -LiteralPath $planStatePath -Raw
  foreach ($command in @('activate', 'tick', 'untick', 'cycle-start', 'cycle-finish', 'complete', 'block', 'resume', 'status')) {
    if ($planState -notmatch "case '$command'") {
      $errors.Add("plan-state.mjs missing command: $command")
    }
  }
}

# Discover installed skills from the current synced tree.
$installedSkillNames = @{}
if (Test-Path -LiteralPath $skillsPath) {
  Get-ChildItem -LiteralPath $skillsPath -Directory | ForEach-Object {
    $skillFile = Join-Path $_.FullName 'SKILL.md'
    if (Test-Path -LiteralPath $skillFile) {
      $installedSkillNames[$_.Name] = $skillFile
    } else {
      $errors.Add("Skill directory is missing SKILL.md: $($_.Name)")
    }
  }
}

# Validate every installed skill has valid metadata and an operational body.
# These are deliberately short delegators / single-purpose command skills, not incomplete workflows.
$intentionalShortSkills = @(
  'grill-me'
  'grill-with-docs'
  'wait-what'
)
$skillRouterPath = Join-Path $promptPath 'skill-routing.md'
$skillRouterText = if (Test-Path -LiteralPath $skillRouterPath) { Get-Content -LiteralPath $skillRouterPath -Raw } else { '' }

foreach ($entry in $installedSkillNames.GetEnumerator()) {
  $skillName = $entry.Key
  $skillText = Get-Content -LiteralPath $entry.Value -Raw
  if ($skillText -notmatch '(?s)\A\uFEFF?---\s*\r?\n(?<front>.*?)\r?\n---\s*(?<body>.*)\z') {
    $errors.Add("Skill is missing valid YAML frontmatter: $skillName")
    continue
  }

  $frontmatter = $Matches['front']
  $body = $Matches['body']
  if ($frontmatter -notmatch '(?m)^name:\s*\S+') {
    $errors.Add("Skill frontmatter is missing name: $skillName")
  }
  if ($frontmatter -notmatch '(?m)^description:\s*\S+') {
    $errors.Add("Skill frontmatter is missing description: $skillName")
  }
  if ([string]::IsNullOrWhiteSpace($body)) {
    $errors.Add("Skill has no instruction body: $skillName")
  } elseif (
    [System.Text.Encoding]::UTF8.GetByteCount($body.Trim()) -lt 500 -and
    $skillName -notin $intentionalShortSkills
  ) {
    $errors.Add("Skill instruction body is unexpectedly short (<500 bytes): $skillName")
  }

  $quotedSkillName = [string][char]96 + $skillName + [string][char]96
  if (-not $skillRouterText.Contains($quotedSkillName)) {
    $errors.Add("Skill is not classified in prompts/skill-routing.md: $skillName")
  }
}

# Prevent prompt self-routing and validate local prompt references.
$tick = [string][char]96
$quotedTick = [regex]::Escape($tick)
Get-ChildItem -LiteralPath $promptPath -Filter '*.md' -File | ForEach-Object {
  $file = $_
  $text = Get-Content -LiteralPath $file.FullName -Raw
  $quotedBase = $tick + $file.Name + $tick
  if ($text.Contains($quotedBase)) {
    $errors.Add("Self-reference detected in prompt: $($file.Name)")
  }

  $markdownPattern = $quotedTick + '([^' + $tick + '\r\n]+\.md)' + $quotedTick
  $matches = [regex]::Matches($text, $markdownPattern)
  foreach ($match in $matches) {
    $name = $match.Groups[1].Value.Trim()
    if (
      $name -in @('AGENTS.md', 'SKILL.md', 'CONTEXT.md', 'CONTEXT-MAP.md') -or
      $name -like '*.plan.md' -or
      $name -like '@.cursor/*' -or
      $name -like '.cursor/*' -or
      $name -like 'graphify-out/*' -or
      $name -like '*/SKILL.md' -or
      $name -like '*/*SKILL.md'
    ) {
      continue
    }

    if ($name -match '[/\\]') {
      $candidate = Join-Path $rootPath $name
    } else {
      $candidate = Join-Path $promptPath $name
    }

    if (-not (Test-Path -LiteralPath $candidate)) {
      $errors.Add("Broken prompt reference in $($file.Name): $name")
    }
  }
}

# Explicit skill-path references must resolve after every upstream sync.
$instructionFiles = @((Join-Path $rootPath 'AGENTS.md')) +
  @(Get-ChildItem -LiteralPath $promptPath -Filter '*.md' -File | Select-Object -ExpandProperty FullName)

foreach ($filePath in $instructionFiles) {
  if (-not (Test-Path -LiteralPath $filePath)) { continue }
  $text = Get-Content -LiteralPath $filePath -Raw
  $pathMatches = [regex]::Matches($text, '(?:@\.cursor/)?skills/([A-Za-z0-9_-]+)/SKILL\.md')
  foreach ($match in $pathMatches) {
    $skillName = $match.Groups[1].Value
    if (-not $installedSkillNames.ContainsKey($skillName)) {
      $errors.Add("Broken skill reference in $([System.IO.Path]::GetFileName($filePath)): $skillName")
    }
  }
}

# Build the set of explicitly referenced skill names.
$referencedSkills = @{}
foreach ($filePath in $instructionFiles) {
  if (-not (Test-Path -LiteralPath $filePath)) { continue }
  $text = Get-Content -LiteralPath $filePath -Raw
  $tokens = [regex]::Matches($text, $quotedTick + '([A-Za-z0-9][A-Za-z0-9_-]*)' + $quotedTick)
  foreach ($token in $tokens) {
    $name = $token.Groups[1].Value
    if ($installedSkillNames.ContainsKey($name)) {
      $referencedSkills[$name] = $true
    }
  }
}

$unreferencedSkills = $installedSkillNames.Keys | Where-Object { -not $referencedSkills.ContainsKey($_) } | Sort-Object
if ($unreferencedSkills.Count -gt 0) {
  $warnings.Add("Skills not directly referenced by AGENTS.md/prompts: $($unreferencedSkills -join ', ')")
}

# Validate pinned upstream skill provenance and require complete skill coverage.
$skillLockPath = Join-Path $rootPath 'docs/skill-upstream-lock.json'
if (Test-Path -LiteralPath $skillLockPath) {
  try {
    $skillLock = Get-Content -LiteralPath $skillLockPath -Raw | ConvertFrom-Json
    if ($skillLock.schemaVersion -ne 1) {
      $errors.Add('docs/skill-upstream-lock.json must declare schemaVersion: 1')
    }

    $sourceIds = @{}
    foreach ($source in @($skillLock.sources)) {
      if ([string]::IsNullOrWhiteSpace($source.id) -or [string]::IsNullOrWhiteSpace($source.repository)) {
        $errors.Add('Skill upstream source is missing id or repository')
        continue
      }
      if ($source.commit -notmatch '^[0-9a-f]{40}
$sizeLimits = @{
  'AGENTS.md' = 24000
  'prompts/skill-routing.md' = 12000
  'prompts/context-management.md' = 6000
  'prompts/frontend.md' = 8000
  'prompts/backend.md' = 8000
  'prompts/backend-node.md' = 8000
  'prompts/security-baseline.md' = 8000
  'prompts/project-init.md' = 5000
  'prompts/project-init-fe.md' = 5000
  'prompts/project-init-be.md' = 6000
  'prompts/project-init-split.md' = 7000
  'prompts/project-init-contract.md' = 5000
  'prompts/ui-design-to-code.md' = 6000
}

foreach ($entry in $sizeLimits.GetEnumerator()) {
  $targetPath = Join-Path $rootPath $entry.Key
  if (Test-Path -LiteralPath $targetPath) {
    $length = (Get-Item -LiteralPath $targetPath).Length
    if ($length -gt $entry.Value) {
      $errors.Add("Prompt exceeds size guardrail: $($entry.Key) ($length > $($entry.Value) bytes)")
    }
  }
}

# Canonical ownership smoke checks.
$ownershipChecks = @(
  @('AGENTS.md', 'existing plan reuse|reuse that file|first unchecked todo|materially different scope')
  @('AGENTS.md', 'skill-routing.md|context-management.md|autonomous-execution.md')
  @('prompts/skill-routing.md', 'core engineering|security|invocation discipline|guarded')
  @('AGENTS.md', 'context-management.md|Autonomous execution|reference-crosscheck.md')
  @('prompts/context-management.md', 'read-before-load|context lifecycle|graph and symbol discovery|evidence efficiency')
  @('prompts/autonomous-execution.md', 'existing plan discovery and reuse|first unchecked task-specific todo|do not create a second|resume --reason')
  @('prompts/review-output-baseline.md', 'severity|finding bar|invariant falsification|spec-scope-reviewer|defect-regression-reviewer|read-only')
  @('prompts/reference-crosscheck.md', 'Implementation Risk Contract|counterexamples|verification mapping')
  @('prompts/autonomous-execution.md', 'Agent Execution TODO|cycle-start|Verification Evidence|3 review/fix/test cycles')
  @('prompts/security-baseline.md', 'authentication|authorization|security verification')
  @('prompts/ui-design-to-code.md', 'Design Contract|ui-design-validator|frontend.md')
  @('prompts/project-init-split.md', 'orchestration workflow|child workflows|API contract')
)

foreach ($check in $ownershipChecks) {
  $relative = $check[0]
  $targetPath = Join-Path $rootPath $relative
  if (Test-Path -LiteralPath $targetPath) {
    $text = (Get-Content -LiteralPath $targetPath -Raw).ToLowerInvariant()
    $patterns = $check[1].Split('|')
    foreach ($pattern in $patterns) {
      if ($text -notlike "*$($pattern.ToLowerInvariant())*") {
        $errors.Add("Canonical ownership smoke check failed: $relative missing '$pattern'")
      }
    }
  }
}

if ($errors.Count -gt 0) {
  Write-Host 'Workspace prompt validation: FAIL'
  $errors | ForEach-Object { Write-Host "- $_" }
  if ($warnings.Count -gt 0) {
    Write-Host 'Warnings:'
    $warnings | ForEach-Object { Write-Host "- $_" }
  }
  exit 1
}

Write-Host 'Workspace prompt validation: PASS'
Write-Host "Prompts checked: $((Get-ChildItem -LiteralPath $promptPath -Filter '*.md' -File).Count)"
Write-Host "Installed skills discovered: $($installedSkillNames.Count)"
if ($warnings.Count -gt 0) {
  Write-Host 'Warnings:'
  $warnings | ForEach-Object { Write-Host "- $_" }
}
Write-Host 'Kernel, canonical owners, prompt references, skill references and bodies, hook config, plan execution state, context policy, size guardrails, and validator paths are consistent.'
exit 0
) {
        $errors.Add("Skill upstream source has an invalid pinned commit: $($source.id)")
      }
      if ($sourceIds.ContainsKey($source.id)) {
        $errors.Add("Duplicate skill upstream source id: $($source.id)")
      } else {
        $sourceIds[$source.id] = $true
      }
    }

    $lockedSkills = @{}
    foreach ($skill in @($skillLock.skills)) {
      if ([string]::IsNullOrWhiteSpace($skill.name) -or [string]::IsNullOrWhiteSpace($skill.source)) {
        $errors.Add('Skill lock entry is missing name or source')
        continue
      }
      if (-not $sourceIds.ContainsKey($skill.source)) {
        $errors.Add("Skill lock entry references an unknown source: $($skill.name) -> $($skill.source)")
      }
      if ($skill.status -notin @('synced', 'verified-current', 'workspace-adapted', 'partially-synced')) {
        $errors.Add("Skill lock entry has an invalid sync status: $($skill.name)")
      }
      if ($lockedSkills.ContainsKey($skill.name)) {
        $errors.Add("Duplicate skill lock entry: $($skill.name)")
        continue
      }

      $localRelative = if ($skill.localPath) { $skill.localPath } else { "skills/$($skill.name)/SKILL.md" }
      $localTarget = Join-Path $rootPath $localRelative
      if (-not (Test-Path -LiteralPath $localTarget)) {
        $errors.Add("Skill lock entry points to a missing local file: $($skill.name) -> $localRelative")
      }
      $lockedSkills[$skill.name] = $true
    }

    foreach ($localOnly in @($skillLock.localOnlySkills)) {
      if ([string]::IsNullOrWhiteSpace($localOnly)) { continue }
      if ($lockedSkills.ContainsKey($localOnly)) {
        $errors.Add("Skill is both upstream-locked and local-only: $localOnly")
      }
      $localPath = Join-Path $skillsPath "$localOnly/SKILL.md"
      if (-not (Test-Path -LiteralPath $localPath)) {
        $errors.Add("Local-only skill is missing SKILL.md: $localOnly")
      }
      $lockedSkills[$localOnly] = $true
    }

    foreach ($installedName in $installedSkillNames.Keys) {
      if (-not $lockedSkills.ContainsKey($installedName)) {
        $errors.Add("Installed skill is missing from docs/skill-upstream-lock.json: $installedName")
      }
    }
    foreach ($lockedName in $lockedSkills.Keys) {
      if (-not $installedSkillNames.ContainsKey($lockedName)) {
        $errors.Add("Skill lock references an uninstalled skill: $lockedName")
      }
    }
  } catch {
    $errors.Add("Invalid docs/skill-upstream-lock.json: $($_.Exception.Message)")
  }
}

# Prompt-size guardrails.
$sizeLimits = @{
  'AGENTS.md' = 24000
  'prompts/skill-routing.md' = 12000
  'prompts/context-management.md' = 6000
  'prompts/frontend.md' = 8000
  'prompts/backend.md' = 8000
  'prompts/backend-node.md' = 8000
  'prompts/security-baseline.md' = 8000
  'prompts/project-init.md' = 5000
  'prompts/project-init-fe.md' = 5000
  'prompts/project-init-be.md' = 6000
  'prompts/project-init-split.md' = 7000
  'prompts/project-init-contract.md' = 5000
  'prompts/ui-design-to-code.md' = 6000
}

foreach ($entry in $sizeLimits.GetEnumerator()) {
  $targetPath = Join-Path $rootPath $entry.Key
  if (Test-Path -LiteralPath $targetPath) {
    $length = (Get-Item -LiteralPath $targetPath).Length
    if ($length -gt $entry.Value) {
      $errors.Add("Prompt exceeds size guardrail: $($entry.Key) ($length > $($entry.Value) bytes)")
    }
  }
}

# Canonical ownership smoke checks.
$ownershipChecks = @(
  @('AGENTS.md', 'existing plan reuse|reuse that file|first unchecked todo|materially different scope')
  @('AGENTS.md', 'skill-routing.md|context-management.md|autonomous-execution.md')
  @('prompts/skill-routing.md', 'core engineering|security|invocation discipline|guarded')
  @('AGENTS.md', 'context-management.md|Autonomous execution|reference-crosscheck.md')
  @('prompts/context-management.md', 'read-before-load|context lifecycle|graph and symbol discovery|evidence efficiency')
  @('prompts/autonomous-execution.md', 'existing plan discovery and reuse|first unchecked task-specific todo|do not create a second|resume --reason')
  @('prompts/review-output-baseline.md', 'severity|finding bar|invariant falsification|spec-scope-reviewer|defect-regression-reviewer|read-only')
  @('prompts/reference-crosscheck.md', 'Implementation Risk Contract|counterexamples|verification mapping')
  @('prompts/autonomous-execution.md', 'Agent Execution TODO|cycle-start|Verification Evidence|3 review/fix/test cycles')
  @('prompts/security-baseline.md', 'authentication|authorization|security verification')
  @('prompts/ui-design-to-code.md', 'Design Contract|ui-design-validator|frontend.md')
  @('prompts/project-init-split.md', 'orchestration workflow|child workflows|API contract')
)

foreach ($check in $ownershipChecks) {
  $relative = $check[0]
  $targetPath = Join-Path $rootPath $relative
  if (Test-Path -LiteralPath $targetPath) {
    $text = (Get-Content -LiteralPath $targetPath -Raw).ToLowerInvariant()
    $patterns = $check[1].Split('|')
    foreach ($pattern in $patterns) {
      if ($text -notlike "*$($pattern.ToLowerInvariant())*") {
        $errors.Add("Canonical ownership smoke check failed: $relative missing '$pattern'")
      }
    }
  }
}

if ($errors.Count -gt 0) {
  Write-Host 'Workspace prompt validation: FAIL'
  $errors | ForEach-Object { Write-Host "- $_" }
  if ($warnings.Count -gt 0) {
    Write-Host 'Warnings:'
    $warnings | ForEach-Object { Write-Host "- $_" }
  }
  exit 1
}

Write-Host 'Workspace prompt validation: PASS'
Write-Host "Prompts checked: $((Get-ChildItem -LiteralPath $promptPath -Filter '*.md' -File).Count)"
Write-Host "Installed skills discovered: $($installedSkillNames.Count)"
if ($warnings.Count -gt 0) {
  Write-Host 'Warnings:'
  $warnings | ForEach-Object { Write-Host "- $_" }
}
Write-Host 'Kernel, canonical owners, prompt references, skill references and bodies, hook config, plan execution state, context policy, size guardrails, and validator paths are consistent.'
exit 0
