<#
.SYNOPSIS
  Replaces text in the names of all files in a folder.
.DESCRIPTION
  Ders   : lessons/4-workflow/27-metin-isleme.md
  Rehber : reference/files.md
  Kart   : scripts/files/bulk-rename.md

  Previews by default. The search is literal and case-sensitive, covers the
  whole file name and does not enter subfolders. If two files would get the
  same name, or a target exists, nothing is renamed.
.PARAMETER Path
  Folder that contains the files. Defaults to the current folder.
.PARAMETER Find
  Text to find.
.PARAMETER Replace
  New text. May be empty to remove the found text.
.PARAMETER Apply
  Renames the files after asking.
.PARAMETER Yes
  Skips the question. Requires -Apply.
.EXAMPLE
  .\bulk-rename.ps1 -Path .\foto -Find IMG_ -Replace tatil-
.EXAMPLE
  .\bulk-rename.ps1 -Path .\foto -Find IMG_ -Replace tatil- -Apply
.NOTES
  Exit codes: 0 success, preview or no match, 1 name conflict or rename error,
  2 invalid usage.
#>
[CmdletBinding()]
param(
  [string]$Path = '.',
  [string]$Find = '',
  [string]$Replace = '',
  [switch]$Apply,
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

if ($Find -eq '') { Stop-WithError '-Find must not be empty.' }
if (-not $PSBoundParameters.ContainsKey('Replace')) { Stop-WithError '-Replace is required.' }
if ($Replace.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0) { Stop-WithError '-Replace contains a character that is not allowed in file names.' }
if ($Yes -and -not $Apply) { Stop-WithError '-Yes requires -Apply.' }
if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path -PathType Container)) {
  Stop-WithError "target folder not found: $Path"
}
$root = (Resolve-Path -LiteralPath $Path).ProviderPath

$plan = @(Get-ChildItem -LiteralPath $root -File | Sort-Object Name | ForEach-Object {
    $new = $_.Name.Replace($Find, $Replace)
    if ($new -cne $_.Name) { [pscustomobject]@{ Old = $_.Name; New = $new } }
  })
if ($plan.Count -eq 0) { Write-Output 'No file name contains the text.'; exit 0 }

$seen = @{}
$conflicts = New-Object 'System.Collections.Generic.List[string]'
foreach ($item in $plan) {
  $key = $item.New.ToUpperInvariant()
  if ($item.New.Trim(' ', '.') -eq '' -or $item.New -match '[ .]$') {
    $conflicts.Add("$($item.Old): the new name '$($item.New)' is not valid")
  } elseif ($seen.ContainsKey($key)) {
    $conflicts.Add("$($item.Old) and $($seen[$key]) would both become $($item.New)")
  } elseif ($key -ne $item.Old.ToUpperInvariant() -and (Test-Path -LiteralPath (Join-Path $root $item.New))) {
    $conflicts.Add("$($item.Old): $($item.New) already exists")
  }
  $seen[$key] = $item.Old
}
if ($conflicts.Count -gt 0) {
  foreach ($line in $conflicts) { [Console]::Error.WriteLine("Conflict: $line") }
  Stop-WithError 'nothing was renamed.' 1
}

foreach ($item in $plan) { Write-Output "$($item.Old)  ->  $($item.New)" }
Write-Output ''
if (-not $Apply) { Write-Output "$($plan.Count) files would be renamed. Preview only, add -Apply to rename."; exit 0 }
if (-not (Confirm-Action "Rename $($plan.Count) files?")) { Write-Output 'Cancelled.'; exit 0 }

$done = 0
foreach ($item in $plan) {
  try {
    # File.Move fails instead of overwriting.
    [IO.File]::Move((Join-Path $root $item.Old), (Join-Path $root $item.New))
    $done++
  } catch {
    [Console]::Error.WriteLine("Error: $($item.Old): $($_.Exception.Message)")
  }
}
Write-Output "Renamed $done files."
if ($done -lt $plan.Count) { exit 1 }
exit 0
