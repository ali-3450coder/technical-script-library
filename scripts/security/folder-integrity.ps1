<#
.SYNOPSIS
  Creates and verifies SHA-256 integrity manifests for a directory tree.
.DESCRIPTION
  Ders   : lessons/2-security/16-dosya-dogrulama.md
  Rehber : reference/files.md
  Kart   : scripts/security/folder-integrity.md
.PARAMETER Path
  Target directory to hash or verify. Required.
.PARAMETER Manifest
  Manifest file path (<sha256>  <relative-path>). Must be stored outside -Path. Required.
.PARAMETER Mode
  Operation mode: Create (default) or Verify.
.PARAMETER Force
  With -Mode Create: allows overwriting an existing manifest file.
.PARAMETER DryRun
  Shows what would be hashed or verified without writing any files. -WhatIf does the same.
.PARAMETER Json
  Prints structured output as compact JSON. Cannot be combined with -DryRun or -WhatIf.
.EXAMPLE
  .\folder-integrity.ps1 -Path .\docs -Manifest ..\docs.sha256 -Mode Create
.EXAMPLE
  .\folder-integrity.ps1 -Path .\docs -Manifest ..\docs.sha256 -Mode Verify
.EXAMPLE
  .\folder-integrity.ps1 -Path .\docs -Manifest ..\docs.sha256 -Mode Verify -Json
.NOTES
  Exit codes:
    0  Success (Create completed, or Verify found zero differences).
    1  Verify found modified, added, or removed files.
       PowerShell parameter-binding errors (such as an invalid -Mode value) also exit 1.
    2  Usage, validation, manifest format, or I/O error.
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
  [string]$Path,
  [string]$Manifest,
  [ValidateSet('Create', 'Verify')][string]$Mode = 'Create',
  [switch]$Force,
  [switch]$DryRun,
  [switch]$Json
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($Json -and ($DryRun -or $WhatIfPreference)) {
  [Console]::Error.WriteLine('Error: Use either -Json or -DryRun.')
  exit 2
}
if ($Force -and $Mode -ne 'Create') {
  [Console]::Error.WriteLine('Error: -Force is only valid with -Mode Create.')
  exit 2
}
if ([string]::IsNullOrWhiteSpace($Path)) {
  [Console]::Error.WriteLine('Error: -Path is required.')
  exit 2
}
if ([string]::IsNullOrWhiteSpace($Manifest)) {
  [Console]::Error.WriteLine('Error: -Manifest is required.')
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

$rootTrimmed = $rootFull.TrimEnd('\', '/')
$sepChar = [System.IO.Path]::DirectorySeparatorChar
$rootPrefix = $rootTrimmed + $sepChar

try {
  $manifestRaw = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Manifest)
  $manifestFull = [System.IO.Path]::GetFullPath($manifestRaw)
} catch {
  [Console]::Error.WriteLine("Error: invalid manifest path '$Manifest': $($_.Exception.Message)")
  exit 2
}

if (Test-Path -LiteralPath $manifestFull -PathType Container) {
  [Console]::Error.WriteLine("Error: manifest path is a directory: $manifestFull")
  exit 2
}

$manifestParent = Split-Path -Path $manifestFull -Parent
$manifestLeaf = Split-Path -Path $manifestFull -Leaf
if ([string]::IsNullOrWhiteSpace($manifestParent) -or [string]::IsNullOrWhiteSpace($manifestLeaf)) {
  [Console]::Error.WriteLine("Error: invalid manifest path: $Manifest")
  exit 2
}
if (-not (Test-Path -LiteralPath $manifestParent -PathType Container)) {
  [Console]::Error.WriteLine("Error: manifest parent directory not found: $manifestParent")
  exit 2
}

try {
  $manifestParentResolved = [System.IO.Path]::GetFullPath((Resolve-Path -LiteralPath $manifestParent).ProviderPath)
  $manifestFull = Join-Path -Path $manifestParentResolved -ChildPath $manifestLeaf
} catch {
  [Console]::Error.WriteLine("Error: failed to resolve manifest parent directory '$manifestParent': $($_.Exception.Message)")
  exit 2
}

$pathCmp = if ($sepChar -eq '\') {
  [System.StringComparison]::OrdinalIgnoreCase
} else {
  [System.StringComparison]::Ordinal
}

$manifestTrimmed = $manifestFull.TrimEnd('\', '/')
if ($manifestTrimmed.Equals($rootTrimmed, $pathCmp) -or
    $manifestFull.StartsWith($rootPrefix, $pathCmp)) {
  [Console]::Error.WriteLine("Error: manifest file must be stored outside the target directory: $manifestFull")
  exit 2
}

function Get-RelativeFileMap {
  param(
    [string]$RootDir,
    [string]$Prefix
  )
  $map = New-Object 'System.Collections.Generic.Dictionary[string, string]' ([System.StringComparer]::Ordinal)
  $keys = New-Object 'System.Collections.Generic.List[string]'
  $files = @(Get-ChildItem -LiteralPath $RootDir -Recurse -File -Force -ErrorAction Stop)
  foreach ($f in $files) {
    $full = $f.FullName
    if (-not $full.StartsWith($Prefix, $pathCmp)) {
      throw "File '$full' is outside target directory '$RootDir'."
    }
    $rel = $full.Substring($Prefix.Length).Replace('\', '/')
    if ($rel.IndexOf("`n") -ge 0 -or $rel.IndexOf("`r") -ge 0) {
      throw "Unsupported newline character in file path: $rel"
    }
    $map[$rel] = $full
    $keys.Add($rel)
  }
  $keys.Sort([System.StringComparer]::Ordinal)
  return [pscustomobject]@{
    Keys = $keys
    Map  = $map
  }
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function ConvertTo-AsciiJson {
  param([object]$InputObject)
  $rawJson = ConvertTo-Json -InputObject $InputObject -Compress -Depth 4
  return [System.Text.RegularExpressions.Regex]::Replace(
    $rawJson,
    '[^\x00-\x7F]',
    { param($m) '\u{0:x4}' -f [int][char]$m.Value[0] }
  )
}

if ($Mode -eq 'Create') {
  if ((Test-Path -LiteralPath $manifestFull -PathType Leaf) -and -not $Force) {
    [Console]::Error.WriteLine("Error: manifest already exists: $manifestFull (use -Force to overwrite).")
    exit 2
  }

  try {
    $scan = Get-RelativeFileMap -RootDir $rootFull -Prefix $rootPrefix
  } catch {
    [Console]::Error.WriteLine("Error: failed to scan target directory '$rootFull': $($_.Exception.Message)")
    exit 2
  }

  $fileCount = $scan.Keys.Count
  if ($DryRun -or $WhatIfPreference) {
    Write-Output "Dry-Run: would hash $fileCount file(s) from '$rootFull' and write manifest to '$manifestFull'."
    return
  }

  $lines = New-Object 'System.Collections.Generic.List[string]'
  try {
    foreach ($rel in $scan.Keys) {
      $hashObj = Get-FileHash -LiteralPath $scan.Map[$rel] -Algorithm SHA256 -ErrorAction Stop
      $lines.Add("$($hashObj.Hash.ToLowerInvariant())  $rel")
    }
    if ($PSCmdlet.ShouldProcess($manifestFull, "Write SHA-256 manifest for $rootFull ($fileCount files)")) {
      $content = if ($lines.Count -gt 0) { ($lines.ToArray() -join "`n") + "`n" } else { '' }
      [System.IO.File]::WriteAllText($manifestFull, $content, $utf8NoBom)
    }
  } catch {
    [Console]::Error.WriteLine("Error: failed to create manifest '$manifestFull': $($_.Exception.Message)")
    exit 2
  }

  $summary = [pscustomobject]@{
    Mode      = 'Create'
    Path      = $rootFull
    Manifest  = $manifestFull
    FileCount = $fileCount
  }
  if ($Json) {
    ConvertTo-AsciiJson -InputObject $summary
    return
  }
  $summary | Select-Object Mode, Path, Manifest, FileCount, @{ Name = 'Status'; Expression = { 'created' } }
  return
}

# Verify mode
if (-not (Test-Path -LiteralPath $manifestFull -PathType Leaf)) {
  [Console]::Error.WriteLine("Error: manifest file not found: $manifestFull")
  exit 2
}

$manifestMap = New-Object 'System.Collections.Generic.Dictionary[string, string]' ([System.StringComparer]::Ordinal)
$manifestKeys = New-Object 'System.Collections.Generic.List[string]'
try {
  $rawLines = [System.IO.File]::ReadAllLines($manifestFull, [System.Text.Encoding]::UTF8)
} catch {
  [Console]::Error.WriteLine("Error: failed to read manifest '$manifestFull': $($_.Exception.Message)")
  exit 2
}

$lineNo = 0
foreach ($rawLine in $rawLines) {
  $lineNo++
  $line = $rawLine
  if ($lineNo -eq 1 -and $line.Length -gt 0 -and $line[0] -eq [char]0xFEFF) {
    $line = $line.Substring(1)
  }
  if ($line -notmatch '^([0-9a-fA-F]{64})  (.+)$') {
    [Console]::Error.WriteLine("Error: malformed manifest at line ${lineNo}: $manifestFull")
    exit 2
  }
  $mHash = $Matches[1].ToLowerInvariant()
  $mPath = $Matches[2]
  if ($mPath.StartsWith('/') -or $mPath.IndexOf('\') -ge 0 -or
      $mPath -eq '..' -or $mPath.StartsWith('../') -or
      $mPath.EndsWith('/..') -or $mPath.IndexOf('/../') -ge 0) {
    [Console]::Error.WriteLine("Error: invalid relative path in manifest at line ${lineNo}: $mPath")
    exit 2
  }
  if ($manifestMap.ContainsKey($mPath)) {
    [Console]::Error.WriteLine("Error: duplicate entry in manifest at line ${lineNo}: $mPath")
    exit 2
  }
  $manifestMap[$mPath] = $mHash
  $manifestKeys.Add($mPath)
}
$manifestKeys.Sort([System.StringComparer]::Ordinal)

try {
  $scan = Get-RelativeFileMap -RootDir $rootFull -Prefix $rootPrefix
} catch {
  [Console]::Error.WriteLine("Error: failed to scan target directory '$rootFull': $($_.Exception.Message)")
  exit 2
}

if ($DryRun -or $WhatIfPreference) {
  Write-Output "Dry-Run: would verify $($scan.Keys.Count) file(s) in '$rootFull' against '$manifestFull' ($($manifestKeys.Count) manifest entries)."
  return
}

$modified = New-Object 'System.Collections.Generic.List[string]'
$added = New-Object 'System.Collections.Generic.List[string]'
$removed = New-Object 'System.Collections.Generic.List[string]'
$actualHashes = @{}

try {
  foreach ($rel in $scan.Keys) {
    if (-not $manifestMap.ContainsKey($rel)) {
      $added.Add($rel)
    } else {
      $actualHash = (Get-FileHash -LiteralPath $scan.Map[$rel] -Algorithm SHA256 -ErrorAction Stop).Hash.ToLowerInvariant()
      if ($actualHash -ne $manifestMap[$rel]) {
        $modified.Add($rel)
        $actualHashes[$rel] = $actualHash
      }
    }
  }
} catch {
  [Console]::Error.WriteLine("Error: failed to hash file during verification: $($_.Exception.Message)")
  exit 2
}

foreach ($mPath in $manifestKeys) {
  if (-not $scan.Map.ContainsKey($mPath)) {
    $removed.Add($mPath)
  }
}

$hasChanges = ($modified.Count -gt 0) -or ($added.Count -gt 0) -or ($removed.Count -gt 0)
$status = if ($hasChanges) { 'changed' } else { 'ok' }
$exitCode = if ($hasChanges) { 1 } else { 0 }

if ($Json) {
  $report = [pscustomobject]@{
    Mode     = 'Verify'
    Path     = $rootFull
    Manifest = $manifestFull
    Status   = $status
    Modified = [string[]]$modified.ToArray()
    Added    = [string[]]$added.ToArray()
    Removed  = [string[]]$removed.ToArray()
  }
  ConvertTo-AsciiJson -InputObject $report
  exit $exitCode
}

if (-not $hasChanges) {
  Write-Output "OK: All $($manifestKeys.Count) files match the manifest."
  exit 0
}

# Five properties force list view. PowerShell 5.1 buffers table view, and the
# exit statement below would discard the buffered rows.
$rows = New-Object 'System.Collections.Generic.List[object]'
foreach ($item in $modified) {
  $rows.Add([pscustomobject]@{ Status = 'Modified'; File = $item; Folder = $rootFull; Expected = $manifestMap[$item]; Actual = $actualHashes[$item] })
}
foreach ($item in $added) {
  $rows.Add([pscustomobject]@{ Status = 'Added'; File = $item; Folder = $rootFull; Expected = '-'; Actual = 'not in manifest' })
}
foreach ($item in $removed) {
  $rows.Add([pscustomobject]@{ Status = 'Removed'; File = $item; Folder = $rootFull; Expected = $manifestMap[$item]; Actual = 'missing' })
}
$rows.ToArray()
exit 1
