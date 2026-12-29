<#
.SYNOPSIS
  Sorts the files of a folder into subfolders by type.
.DESCRIPTION
  Ders   : lessons/1-basics/09-kosul-dongu.md
  Rehber : reference/files.md
  Kart   : scripts/files/organize-files.md

  Previews by default. Moves only the files directly in the folder and never
  overwrites. Unknown types, hidden files and unfinished downloads stay where
  they are. Moves are logged so that -Undo can put them back.
.PARAMETER Path
  Folder to organize. Defaults to Downloads.
.PARAMETER Apply
  Moves the files after asking.
.PARAMETER Undo
  Moves the logged files back after asking.
.PARAMETER Yes
  Skips the question. Requires -Apply or -Undo.
.EXAMPLE
  .\organize-files.ps1
.EXAMPLE
  .\organize-files.ps1 -Path D:\Karisik -Apply
.EXAMPLE
  .\organize-files.ps1 -Undo
.NOTES
  Exit codes: 0 success, preview or cancelled, 1 some files could not be moved,
  2 invalid usage.
#>
[CmdletBinding()]
param(
  [string]$Path = (Join-Path $HOME 'Downloads'),
  [switch]$Apply,
  [switch]$Undo,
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

if ($Apply -and $Undo) { Stop-WithError 'use either -Apply or -Undo.' }
if ($Yes -and -not ($Apply -or $Undo)) { Stop-WithError '-Yes requires -Apply or -Undo.' }

$types = [ordered]@{
  Images    = 'jpg jpeg png gif webp bmp svg heic tif tiff ico raw psd'
  Videos    = 'mp4 mkv mov avi webm wmv m4v mpg mpeg'
  Audio     = 'mp3 wav flac m4a ogg aac wma opus'
  Documents = 'pdf doc docx xls xlsx ppt pptx odt ods odp txt md rtf csv epub'
  Archives  = 'zip rar 7z tar gz tgz bz2 xz zst iso'
  Programs  = 'exe msi msix appx apk deb rpm appimage'
}
$folderOf = @{}
foreach ($folder in $types.Keys) {
  foreach ($extension in $types[$folder].Split(' ')) { $folderOf[".$extension"] = $folder }
}

$root = Resolve-TargetFolder $Path
if (Test-Path -LiteralPath (Join-Path $root '.git')) { Stop-WithError "refusing to organize a Git repository: $root" }
$log = Join-Path $root '.organize-files.log'
$utf8 = New-Object System.Text.UTF8Encoding $false

if ($Undo) {
  if (-not (Test-Path -LiteralPath $log -PathType Leaf)) { Write-Output 'Nothing to undo.'; exit 0 }
  $moves = @([IO.File]::ReadAllLines($log, $utf8) | Where-Object {
      $parts = $_.Split('/')
      $parts.Count -eq 2 -and $types.Contains($parts[0]) -and $parts[1] -notin @('', '.', '..') -and $parts[1].IndexOf('\') -lt 0
    } | Select-Object -Unique)
  if (-not (Confirm-Action "Move $($moves.Count) files back to ${root}?")) { Write-Output 'Cancelled.'; exit 0 }
  $left = New-Object 'System.Collections.Generic.List[string]'
  $done = 0
  foreach ($move in $moves) {
    $folder, $name = $move.Split('/')
    $from = Join-Path (Join-Path $root $folder) $name
    if (-not (Test-Path -LiteralPath $from -PathType Leaf)) { continue }
    try {
      [IO.File]::Move($from, (Join-Path $root $name))
      $done++
    } catch {
      [Console]::Error.WriteLine("Skipped: ${move}: $($_.Exception.Message)")
      $left.Add($move)
    }
  }
  foreach ($folder in $types.Keys) {
    $full = Join-Path $root $folder
    if ((Test-Path -LiteralPath $full -PathType Container) -and @(Get-ChildItem -LiteralPath $full -Force).Count -eq 0) {
      [IO.Directory]::Delete($full)
    }
  }
  if ($left.Count -gt 0) { [IO.File]::WriteAllLines($log, $left.ToArray(), $utf8) } else { [IO.File]::Delete($log) }
  Write-Output "Moved $done files back."
  if ($left.Count -gt 0) { exit 1 }
  exit 0
}

$plan = New-Object 'System.Collections.Generic.List[object]'
$conflicts = 0
$others = 0
foreach ($file in @(Get-ChildItem -LiteralPath $root -File | Sort-Object Name)) {
  $folder = $folderOf[$file.Extension.ToLowerInvariant()]
  if (-not $folder) { $others++; continue }
  if (Test-Path -LiteralPath (Join-Path (Join-Path $root $folder) $file.Name)) {
    [Console]::Error.WriteLine("Skipped: $folder/$($file.Name) already exists.")
    $conflicts++
    continue
  }
  $plan.Add([pscustomobject]@{ Folder = $folder; Name = $file.Name })
}

if ($plan.Count -eq 0) { Write-Output "Nothing to organize in $root."; exit 0 }
foreach ($group in ($plan | Group-Object Folder | Sort-Object Name)) {
  Write-Output "$($group.Name) ($($group.Count))"
  foreach ($entry in $group.Group) { Write-Output "  $($entry.Name)" }
}
Write-Output ''
Write-Output "$($plan.Count) files to move, $($others + $conflicts) left in place, in $root."
if (-not $Apply) { Write-Output 'Preview only. Add -Apply to move the files.'; exit 0 }
if (-not (Confirm-Action "Move $($plan.Count) files?")) { Write-Output 'Cancelled.'; exit 0 }

$done = 0
foreach ($entry in $plan) {
  $target = Join-Path $root $entry.Folder
  try {
    $null = [IO.Directory]::CreateDirectory($target)
    # File.Move fails instead of overwriting.
    [IO.File]::Move((Join-Path $root $entry.Name), (Join-Path $target $entry.Name))
    $done++
    [IO.File]::AppendAllText($log, "$($entry.Folder)/$($entry.Name)`n", $utf8)
  } catch {
    [Console]::Error.WriteLine("Skipped: $($entry.Name): $($_.Exception.Message)")
  }
}
Write-Output "Moved $done files. Run with -Undo to put them back."
if ($done -lt $plan.Count) { exit 1 }
exit 0
