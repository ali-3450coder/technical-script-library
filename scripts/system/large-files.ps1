<#
.SYNOPSIS
  Reports the largest files recursively under a target directory.
.DESCRIPTION
  Ders   : lessons/3-sysadmin/18-disk-depolama.md
  Rehber : reference/system.md
  Kart   : scripts/system/large-files.md
.PARAMETER Path
  Target directory to scan recursively. Defaults to the current directory ('.').
.PARAMETER Top
  Maximum number of largest files to return. Must be a positive integer (>= 1). Defaults to 10.
.PARAMETER Json
  Prints the file list as a compact JSON array. Cannot be combined with -DryRun or -WhatIf.
.PARAMETER DryRun
  Prints a dry-run notice without scanning files. -WhatIf does the same.
.EXAMPLE
  .\large-files.ps1
.EXAMPLE
  .\large-files.ps1 -Path $HOME\Downloads -Top 20
.EXAMPLE
  .\large-files.ps1 -Path .\data -Top 5 -Json
.EXAMPLE
  .\large-files.ps1 -Path .\data -DryRun
.NOTES
  Exit codes:
    0  Success (read-only report completed, even if no files are found).
    1  Unexpected runtime error or PowerShell parameter-binding error (such as a non-integer -Top).
    2  Usage or validation error (invalid -Path, -Top < 1, or combining -Json with -DryRun/-WhatIf).
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
  [string]$Path = '.',
  [int]$Top = 10,
  [switch]$Json,
  [switch]$DryRun
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($Json -and ($DryRun -or $WhatIfPreference)) {
  [Console]::Error.WriteLine('Error: Use either -Json or -DryRun.')
  exit 2
}
if ($Top -lt 1) {
  [Console]::Error.WriteLine("Error: -Top must be a positive integer (>= 1): $Top")
  exit 2
}
if ([string]::IsNullOrWhiteSpace($Path)) {
  [Console]::Error.WriteLine('Error: -Path must not be empty.')
  exit 2
}
if (-not (Test-Path -LiteralPath $Path -PathType Container)) {
  [Console]::Error.WriteLine("Error: target directory not found: $Path")
  exit 2
}

try {
  $rootResolved = (Resolve-Path -LiteralPath $Path).ProviderPath
  $rootFull = [System.IO.Path]::GetFullPath($rootResolved)
} catch {
  [Console]::Error.WriteLine("Error: failed to resolve target directory '$Path': $($_.Exception.Message)")
  exit 2
}

if ($DryRun -or $WhatIfPreference) {
  Write-Output 'Dry-Run: No system changes performed.'
  return
}

$rootTrimmed = $rootFull.TrimEnd('\', '/')
$sepChar = [System.IO.Path]::DirectorySeparatorChar
$rootPrefix = $rootTrimmed + $sepChar
$pathCmp = if ($sepChar -eq '\') {
  [System.StringComparison]::OrdinalIgnoreCase
} else {
  [System.StringComparison]::Ordinal
}

function ConvertTo-AsciiJson {
  param([object]$InputObject)
  $rawJson = ConvertTo-Json -InputObject $InputObject -Compress -Depth 4
  return [System.Text.RegularExpressions.Regex]::Replace(
    $rawJson,
    '[^\x00-\x7F]',
    { param($m) '\u{0:x4}' -f [int][char]$m.Value[0] }
  )
}

$entries = New-Object 'System.Collections.Generic.List[pscustomobject]'
$files = @(Get-ChildItem -LiteralPath $rootFull -Recurse -File -Force -ErrorAction SilentlyContinue)
foreach ($f in $files) {
  $full = $f.FullName
  if ($full.StartsWith($rootPrefix, $pathCmp)) {
    $rel = $full.Substring($rootPrefix.Length).Replace('\', '/')
  } else {
    $rel = $full.Replace('\', '/')
  }
  $sizeBytes = [int64]$f.Length
  $sizeMb = [double][Math]::Round($sizeBytes / 1MB, 2)
  $entries.Add([pscustomobject]@{
    SizeBytes = $sizeBytes
    SizeMB    = $sizeMb
    Path      = $rel
  })
}

if ($entries.Count -gt 1) {
  $entries.Sort([System.Comparison[pscustomobject]]{
    param($a, $b)
    $cmp = $b.SizeBytes.CompareTo($a.SizeBytes)
    if ($cmp -ne 0) { return $cmp }
    return [System.StringComparer]::Ordinal.Compare($a.Path, $b.Path)
  })
}

$limit = [Math]::Min($Top, $entries.Count)
$items = New-Object 'System.Collections.Generic.List[pscustomobject]'
for ($i = 0; $i -lt $limit; $i++) {
  $items.Add($entries[$i])
}

if ($Json) {
  if ($items.Count -eq 0) {
    Write-Output '[]'
  } elseif ($items.Count -eq 1) {
    Write-Output ('[' + (ConvertTo-AsciiJson -InputObject $items[0]) + ']')
  } else {
    Write-Output (ConvertTo-AsciiJson -InputObject $items.ToArray())
  }
  return
}

if ($items.Count -eq 0) {
  Write-Output 'No files found.'
  return
}

# Five properties force list view, so long paths are not truncated.
$rank = 0
foreach ($item in $items) {
  $rank++
  $item | Select-Object @{ Name = 'Rank'; Expression = { $rank } }, SizeBytes, SizeMB, Path, @{ Name = 'Folder'; Expression = { $rootFull } }
}
