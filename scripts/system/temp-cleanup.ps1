<#
.SYNOPSIS
  Deletes old temporary files after showing the total and asking.
.DESCRIPTION
  Ders   : lessons/3-sysadmin/18-disk-depolama.md
  Rehber : reference/system.md
  Kart   : scripts/system/temp-cleanup.md

  A file is old when both its creation and last write times are older than
  -Days. Files in use are skipped and counted. Folders are kept, and links
  are never followed.
.PARAMETER Path
  Folder to clean. Defaults to the temp folder of the current user.
.PARAMETER Days
  Minimum age in days, 1 or more. Default 7.
.PARAMETER DryRun
  Shows what would be deleted and stops. -WhatIf does the same.
.PARAMETER Yes
  Skips the question. Accepted only inside the temp folder of the user.
.EXAMPLE
  .\temp-cleanup.ps1 -DryRun
.EXAMPLE
  .\temp-cleanup.ps1 -Days 30
.NOTES
  Exit codes: 0 success or cancelled, 1 runtime error, 2 invalid usage.
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
  [string]$Path = [IO.Path]::GetTempPath(),
  [int]$Days = 7,
  [switch]$DryRun,
  [switch]$Yes
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Stop-WithError {
  param([string]$Message, [int]$Code = 2)
  [Console]::Error.WriteLine("Error: $Message")
  exit $Code
}

function Confirm-Action {
  param([string]$Question)
  if ($Yes) { return $true }
  if ([Console]::IsInputRedirected -or -not [Environment]::UserInteractive) {
    Stop-WithError 'confirmation required in non-interactive mode. Pass -Yes.'
  }
  return (Read-Host "$Question [y/N]") -in @('y', 'yes', 'e', 'evet')
}

function Format-Size {
  param([int64]$Bytes)
  $unit = if ($Bytes -ge 1GB) { @(1GB, 'GB') } elseif ($Bytes -ge 1MB) { @(1MB, 'MB') } else { @(1KB, 'KB') }
  ($Bytes / $unit[0]).ToString('0.0', [Globalization.CultureInfo]::InvariantCulture) + " $($unit[1])"
}

function Test-Inside {
  param([string]$Child, [string]$Parent)
  return "$Child\".StartsWith("$Parent\", [StringComparison]::OrdinalIgnoreCase)
}

function Resolve-TargetFolder {
  param([string]$Folder)
  if ([string]::IsNullOrWhiteSpace($Folder) -or -not (Test-Path -LiteralPath $Folder -PathType Container)) {
    Stop-WithError "target folder not found: $Folder"
  }
  $full = [IO.Path]::GetFullPath((Resolve-Path -LiteralPath $Folder).ProviderPath).TrimEnd('\')
  if ((Get-Item -LiteralPath "$full\" -Force).Attributes -band [IO.FileAttributes]::ReparsePoint) {
    Stop-WithError "target folder is a link: $full"
  }
  # Refuse drive roots, the home folder, system folders and everything above them.
  $refused = $full -match '^[A-Za-z]:$'
  foreach ($name in @('USERPROFILE', 'SystemRoot', 'ProgramFiles', 'ProgramFiles(x86)', 'ProgramData')) {
    $guarded = [Environment]::GetEnvironmentVariable($name)
    if (-not $guarded) { continue }
    $guarded = [IO.Path]::GetFullPath($guarded).TrimEnd('\')
    if (Test-Inside $guarded $full) { $refused = $true }
    if ($name -ne 'USERPROFILE' -and (Test-Inside $full $guarded) -and
      -not (Test-Inside $full (Join-Path $env:SystemRoot 'Temp'))) { $refused = $true }
  }
  if ($refused) { Stop-WithError "refusing to work on a system or home folder: $full" }
  return $full
}

if ($DryRun -and $Yes) { Stop-WithError 'use either -DryRun or -Yes.' }
if ($Days -lt 1) { Stop-WithError "-Days must be 1 or more: $Days" }
$root = Resolve-TargetFolder $Path
$temp = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\')
if ($Yes -and -not (Test-Inside $root $temp)) {
  Stop-WithError '-Yes is accepted only inside your temp folder. Run without it and answer the question.'
}

$limit = (Get-Date).AddDays(-$Days)
$files = New-Object 'System.Collections.Generic.List[object]'
$pending = New-Object 'System.Collections.Generic.Stack[string]'
$pending.Push($root)
while ($pending.Count -gt 0) {
  foreach ($item in @(Get-ChildItem -LiteralPath $pending.Pop() -Force -ErrorAction SilentlyContinue)) {
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
    if ($item.PSIsContainer) { $pending.Push($item.FullName); continue }
    if ($item.LastWriteTime -lt $limit -and $item.CreationTime -lt $limit) { $files.Add($item) }
  }
}

if ($files.Count -eq 0) { Write-Output "No file older than $Days days in $root."; exit 0 }
$bytes = [int64]($files | Measure-Object Length -Sum).Sum
Write-Output "$($files.Count) files older than $Days days, $(Format-Size $bytes), in $root."
if ($DryRun -or $WhatIfPreference) {
  $files | Sort-Object Length -Descending | Select-Object -First 10 | ForEach-Object {
    Write-Output "  $((Format-Size $_.Length).PadLeft(10))  $($_.FullName.Substring($root.Length).TrimStart('\'))"
  }
  Write-Output 'Dry-Run: No file deleted.'
  exit 0
}
if (-not (Confirm-Action "Delete $($files.Count) files permanently?")) { Write-Output 'Cancelled.'; exit 0 }

$deleted = 0
$freed = [int64]0
foreach ($file in $files) {
  try {
    [IO.File]::Delete($file.FullName)
    $deleted++
    $freed += $file.Length
  } catch {
    Write-Verbose "Skipped $($file.FullName): $($_.Exception.Message)"
  }
}
Write-Output "Deleted $deleted files, freed $(Format-Size $freed). Skipped $($files.Count - $deleted) files in use or protected."
exit 0
