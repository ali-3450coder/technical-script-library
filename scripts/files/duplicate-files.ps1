<#
.SYNOPSIS
  Finds files with identical content and shows the space they waste.
.DESCRIPTION
  Ders   : lessons/2-security/16-dosya-dogrulama.md
  Rehber : reference/files.md
  Kart   : scripts/files/duplicate-files.md

  Compares sizes first, then SHA-256. Read-only: nothing is deleted. Links and
  cloud-only files are not opened.
.PARAMETER Path
  Folder to scan with its subfolders. Defaults to the current folder.
.PARAMETER MinSizeKB
  Ignores files smaller than this, 0 or more. Default 1. Empty files are
  always ignored.
.PARAMETER Json
  Prints one JSON object with WastedBytes, Skipped and Groups.
.EXAMPLE
  .\duplicate-files.ps1 -Path $HOME\Downloads
.EXAMPLE
  .\duplicate-files.ps1 -Path $HOME\Pictures -MinSizeKB 1024 -Json
.NOTES
  Exit codes: 0 success (also when nothing is found), 1 runtime error,
  2 invalid usage.
#>
[CmdletBinding()]
param(
  [string]$Path = '.',
  [int]$MinSizeKB = 1,
  [switch]$Json
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Stop-WithError {
  param([string]$Message, [int]$Code = 2)
  [Console]::Error.WriteLine("Error: $Message")
  exit $Code
}

function ConvertTo-AsciiJson {
  param([object]$InputObject)
  $raw = ConvertTo-Json -InputObject $InputObject -Compress -Depth 5
  [regex]::Replace($raw, '[^\x00-\x7F]', { param($m) '\u{0:x4}' -f [int][char]$m.Value[0] })
}

function Format-Size {
  param([int64]$Bytes)
  $unit = if ($Bytes -ge 1GB) { @(1GB, 'GB') } elseif ($Bytes -ge 1MB) { @(1MB, 'MB') } else { @(1KB, 'KB') }
  ($Bytes / $unit[0]).ToString('0.0', [Globalization.CultureInfo]::InvariantCulture) + " $($unit[1])"
}

if ($MinSizeKB -lt 0) { Stop-WithError "-MinSizeKB must be 0 or more: $MinSizeKB" }
if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path -PathType Container)) {
  Stop-WithError "target folder not found: $Path"
}
$root = (Resolve-Path -LiteralPath $Path).ProviderPath.TrimEnd('\')

$minBytes = [Math]::Max([int64]1, [int64]$MinSizeKB * 1KB)
# Opening an offline or recall-on-access file would download it from the cloud.
$cloudOnly = 0x1000 -bor 0x40000 -bor 0x400000
$bySize = @{}
$skipped = 0
$pending = New-Object 'System.Collections.Generic.Stack[string]'
$pending.Push("$root\")
while ($pending.Count -gt 0) {
  $denied = @()
  $items = @(Get-ChildItem -LiteralPath $pending.Pop() -Force -ErrorAction SilentlyContinue -ErrorVariable denied)
  $skipped += @($denied).Count
  foreach ($item in $items) {
    $flags = [int]$item.Attributes
    # OneDrive marks every file and folder as a reparse point; only real links have a LinkType.
    if (($flags -band 0x400) -and $item.LinkType -in @('SymbolicLink', 'Junction')) { continue }
    if ($item.PSIsContainer) { $pending.Push($item.FullName); continue }
    if ($item.Length -lt $minBytes) { continue }
    if ($flags -band $cloudOnly) { $skipped++; continue }
    if (-not $bySize.ContainsKey($item.Length)) {
      $bySize[$item.Length] = New-Object 'System.Collections.Generic.List[string]'
    }
    $bySize[$item.Length].Add($item.FullName)
  }
}

$groups = New-Object 'System.Collections.Generic.List[object]'
foreach ($size in $bySize.Keys) {
  if ($bySize[$size].Count -lt 2) { continue }
  $byHash = @{}
  foreach ($file in $bySize[$size]) {
    try {
      $hash = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant()
    } catch {
      $skipped++
      continue
    }
    if (-not $byHash.ContainsKey($hash)) { $byHash[$hash] = New-Object 'System.Collections.Generic.List[string]' }
    $byHash[$hash].Add($file.Substring($root.Length).TrimStart('\').Replace('\', '/'))
  }
  foreach ($hash in $byHash.Keys) {
    $count = $byHash[$hash].Count
    if ($count -lt 2) { continue }
    $names = $byHash[$hash].ToArray()
    [Array]::Sort($names, [StringComparer]::Ordinal)
    $groups.Add([pscustomobject]@{
        SizeBytes = [int64]$size; Count = $count; WastedBytes = [int64]$size * ($count - 1); Sha256 = $hash; Files = $names
      })
  }
}
$sorted = @($groups.ToArray() | Sort-Object @{ Expression = 'WastedBytes'; Descending = $true }, Sha256)
$wasted = [int64]0
foreach ($group in $sorted) { $wasted += $group.WastedBytes }

if ($Json) {
  ConvertTo-AsciiJson ([pscustomobject]@{ WastedBytes = $wasted; Skipped = $skipped; Groups = $sorted })
  exit 0
}
if ($skipped -gt 0) { [Console]::Error.WriteLine("Skipped: $skipped unreadable or cloud-only items.") }
if ($sorted.Count -eq 0) { Write-Output 'No duplicate file found.'; exit 0 }
foreach ($group in $sorted) {
  Write-Output "$($group.Count) copies, $(Format-Size $group.SizeBytes) each, $(Format-Size $group.WastedBytes) wasted"
  foreach ($file in $group.Files) { Write-Output "  $file" }
  Write-Output ''
}
Write-Output "$($sorted.Count) duplicate groups, $(Format-Size $wasted) can be freed."
exit 0
