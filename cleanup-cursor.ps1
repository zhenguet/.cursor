# Cursor cache cleanup for Windows PowerShell.
# No destructive action occurs unless -Apply is supplied.
# Agent/chat history and the legacy database backup are retained by default.
[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
param(
    [switch]$Apply,
    [switch]$CleanAgentHistory,
    [switch]$RemoveLegacyDatabaseBackup
)
$ErrorActionPreference = 'Stop'
$cursorRoot = Join-Path $env:APPDATA 'Cursor'
$globalStorage = Join-Path $cursorRoot 'User\globalStorage'
$stateDb = Join-Path $globalStorage 'state.vscdb'
$legacyBackup = Join-Path $globalStorage 'state.vscdb.backup'
$cachePaths = @(
    (Join-Path $cursorRoot 'Cache'),
    (Join-Path $cursorRoot 'CachedData'),
    (Join-Path $cursorRoot 'Code Cache'),
    (Join-Path $cursorRoot 'GPUCache'),
    (Join-Path $cursorRoot 'CachedExtensionVSIXs')
)
Write-Host ''
Write-Host 'Cursor cleanup plan' -ForegroundColor Cyan
Write-Host "Cursor data: $cursorRoot"
Write-Host 'Default cleanup: cache directories only'
Write-Host "Clean Agent/chat history: $([bool]$CleanAgentHistory)"
Write-Host "Remove legacy database backup: $([bool]$RemoveLegacyDatabaseBackup)"
Write-Host ''
if (-not $Apply) {
    Write-Host 'Preview only. No files or processes were changed.' -ForegroundColor Yellow
    Write-Host 'Run again with -Apply to execute the selected operations.'
    Write-Host 'Use -WhatIf -Apply to preview individual ShouldProcess actions.'
    return
}
if (-not (Test-Path -LiteralPath $cursorRoot -PathType Container)) { throw "Cursor data directory was not found: $cursorRoot" }
$runningCursor = @(Get-Process -Name Cursor, CursorHelper -ErrorAction SilentlyContinue)
if ($runningCursor.Count -gt 0 -and -not $WhatIfPreference) { throw 'Close Cursor manually before cleanup. This script will not terminate Cursor processes.' }
if ($runningCursor.Count -gt 0 -and $WhatIfPreference) { Write-Warning 'Cursor is running; preview only. Close Cursor before applying cleanup.' }

Write-Host '[1/3] Cache directories' -ForegroundColor Cyan
foreach ($cachePath in $cachePaths) {
    if (-not (Test-Path -LiteralPath $cachePath)) { Write-Host "Not present: $cachePath" -ForegroundColor DarkGray; continue }
    if ($PSCmdlet.ShouldProcess($cachePath, 'Remove Cursor cache directory')) {
        Remove-Item -LiteralPath $cachePath -Recurse -Force -ErrorAction Stop
        if (Test-Path -LiteralPath $cachePath) { throw "Cache directory still exists after removal: $cachePath" }
        Write-Host "Removed cache: $cachePath" -ForegroundColor Green
    }
}

Write-Host '[2/3] Agent/chat history' -ForegroundColor Cyan
if ($CleanAgentHistory) {
    if (-not (Test-Path -LiteralPath $stateDb -PathType Leaf)) { Write-Host "state.vscdb not found; history cleanup skipped: $stateDb" -ForegroundColor Yellow }
    else {
        $sqlite = Get-Command sqlite3.exe -ErrorAction SilentlyContinue
        if (-not $sqlite) { throw 'sqlite3.exe was not found. Install SQLite, then rerun with -CleanAgentHistory.' }
        $timestamp = Get-Date -Format 'yyyyMMdd_HHmmss'
        $manualBackup = Join-Path $globalStorage "state.vscdb.manual-backup-$timestamp"
        if ($PSCmdlet.ShouldProcess($manualBackup, 'Create a safety backup of the Cursor database')) {
            Copy-Item -LiteralPath $stateDb -Destination $manualBackup -ErrorAction Stop
            $sourceHash = (Get-FileHash -LiteralPath $stateDb -Algorithm SHA256).Hash
            $backupHash = (Get-FileHash -LiteralPath $manualBackup -Algorithm SHA256).Hash
            if ($sourceHash -ne $backupHash) { throw "Database backup verification failed. Original database was not modified. Backup: $manualBackup" }
            Write-Host "Verified database backup: $manualBackup" -ForegroundColor Green
            $sql = @'
.bail on
BEGIN IMMEDIATE;
DELETE FROM cursorDiskKV WHERE key LIKE 'agentKv:%';
DELETE FROM cursorDiskKV WHERE key LIKE 'bubbleId:%';
DELETE FROM cursorDiskKV WHERE key LIKE 'checkpointId:%';
COMMIT;
VACUUM;
PRAGMA integrity_check;
'@
            if ($PSCmdlet.ShouldProcess($stateDb, 'Delete Cursor Agent/chat records after verified backup')) {
                $sqliteOutput = @($sql | & $sqlite.Source -batch -bail $stateDb 2>&1)
                $sqliteExitCode = $LASTEXITCODE
                $integrityResults = @($sqliteOutput | Where-Object { ([string]$_).Trim() -eq 'ok' })
                if ($sqliteExitCode -ne 0 -or $integrityResults.Count -lt 1) {
                    $details = ($sqliteOutput | ForEach-Object { [string]$_ }) -join [Environment]::NewLine
                    throw "SQLite cleanup or integrity verification failed (exit $sqliteExitCode). The verified backup was retained. $details"
                }
                Write-Host 'Agent/chat records cleaned; SQLite integrity check passed.' -ForegroundColor Green
            }
        }
    }
} else { Write-Host 'Retained Agent/chat history. Pass -CleanAgentHistory to opt in.' -ForegroundColor DarkGray }

Write-Host '[3/3] Legacy database backup' -ForegroundColor Cyan
if ($RemoveLegacyDatabaseBackup) {
    if (Test-Path -LiteralPath $legacyBackup -PathType Leaf) {
        if ($PSCmdlet.ShouldProcess($legacyBackup, 'Remove legacy state.vscdb.backup')) {
            Remove-Item -LiteralPath $legacyBackup -Force -ErrorAction Stop
            if (Test-Path -LiteralPath $legacyBackup) { throw "Legacy backup still exists after removal: $legacyBackup" }
            Write-Host "Removed legacy backup: $legacyBackup" -ForegroundColor Green
        }
    } else { Write-Host "Legacy backup not present: $legacyBackup" -ForegroundColor DarkGray }
} else { Write-Host 'Retained legacy state.vscdb.backup.' -ForegroundColor DarkGray }
Write-Host ''
if ($WhatIfPreference) { Write-Host 'WhatIf preview finished. No changes were made.' -ForegroundColor Yellow }
else { Write-Host 'Cleanup operations finished. Review each operation result above.' -ForegroundColor Cyan }
Write-Host 'Manually created state.vscdb.manual-backup-* files are retained.' -ForegroundColor Green
