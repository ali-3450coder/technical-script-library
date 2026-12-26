<#
.SYNOPSIS
  Creates a dated zip backup of a directory and verifies it by extracting and comparing SHA-256 hashes.
.DESCRIPTION
  Ders   : lessons/3-sysadmin/21-yedekleme.md
  Rehber : reference/files.md
  Kart   : scripts/system/verified-backup.md
.PARAMETER Source
  Source directory to back up or compare against. Required.
.PARAMETER Destination
  Destination directory where the dated archive will be saved. Required unless -VerifyOnly is used.
  Cannot be equal to or inside -Source.
.PARAMETER Name
  Optional custom archive filename inside -Destination (no path separators or '..').
  Defaults to '<sourceLeaf>-<yyyy-MM-dd>.zip'. Never overwrites an existing archive.
.PARAMETER VerifyOnly
  Path to an existing zip archive to extract into a temporary folder and verify against -Source
  without creating a new archive. Cannot be combined with -Destination or -Name.
.PARAMETER DryRun
  Shows planned source, archive path, and file count without creating or modifying files.
  -WhatIf does the same.
.PARAMETER Json
  Prints structured output as compact ASCII-escaped JSON. Cannot be combined with -DryRun or -WhatIf.
.EXAMPLE
  .\verified-backup.ps1 -Source .\belgeler -Destination D:\Yedekler
.EXAMPLE
  .\verified-backup.ps1 -Source .\belgeler -Destination D:\Yedekler -DryRun
.EXAMPLE
  .\verified-backup.ps1 -Source .\belgeler -Destination D:\Yedekler -Name proje-v1.zip -Json
.EXAMPLE
  .\verified-backup.ps1 -Source .\belgeler -VerifyOnly D:\Yedekler\proje-v1.zip
.NOTES
  Exit codes:
    0  Backup created and verified (or -VerifyOnly matched every file, or -DryRun succeeded).
    1  Archive creation or verification failed (corrupted archive, missing/extra/modified file).
       PowerShell parameter-binding errors also exit 1.
    2  Usage or safety validation error (missing path, destination inside source, archive already
       exists, invalid -Name, or conflicting flags).
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
  [string]$Source,
  [string]$Destination,
  [string]$Name,
  [string]$VerifyOnly,
  [switch]$DryRun,
  [switch]$Json
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Write '/' separators inside the zip so Linux tools restore the folder structure.
[AppContext]::SetSwitch('Switch.System.IO.Compression.ZipFile.UseBackslash', $false)
Add-Type -AssemblyName System.IO.Compression.FileSystem

$hasName = $PSBoundParameters.ContainsKey('Name')
$hasDest = $PSBoundParameters.ContainsKey('Destination')
$hasVerifyOnly = $PSBoundParameters.ContainsKey('VerifyOnly')

if ($Json -and ($DryRun -or $WhatIfPreference)) {
  [Console]::Error.WriteLine('Error: Use either -Json or -DryRun.')
  exit 2
}

if ($hasVerifyOnly) {
  if ([string]::IsNullOrWhiteSpace($VerifyOnly)) {
    [Console]::Error.WriteLine('Error: -VerifyOnly requires an archive file path.')
    exit 2
  }
  if ($hasDest -or $hasName) {
    [Console]::Error.WriteLine('Error: -VerifyOnly cannot be combined with -Destination or -Name.')
    exit 2
  }
}

if ([string]::IsNullOrWhiteSpace($Source)) {
  [Console]::Error.WriteLine('Error: -Source is required.')
  exit 2
}

if (-not (Test-Path -LiteralPath $Source -PathType Container)) {
  [Console]::Error.WriteLine("Error: source directory not found: $Source")
  exit 2
}

try {
  $sourceResolved = (Resolve-Path -LiteralPath $Source).ProviderPath
  $sourceFull = [System.IO.Path]::GetFullPath($sourceResolved)
} catch {
  [Console]::Error.WriteLine("Error: failed to resolve source directory '$Source': $($_.Exception.Message)")
  exit 2
}

$sepChar = [System.IO.Path]::DirectorySeparatorChar
$pathCmp = if ($sepChar -eq '\') {
  [System.StringComparison]::OrdinalIgnoreCase
} else {
  [System.StringComparison]::Ordinal
}

$sourceTrimmed = $sourceFull.TrimEnd('\', '/')
$sourcePrefix = if ([string]::IsNullOrEmpty($sourceTrimmed)) {
  [string]$sepChar
} else {
  $sourceTrimmed + $sepChar
}

$archivePath = $null
$destFull = $null

if ($hasVerifyOnly) {
  if (-not (Test-Path -LiteralPath $VerifyOnly -PathType Leaf)) {
    [Console]::Error.WriteLine("Error: archive file not found: $VerifyOnly")
    exit 2
  }
  try {
    $archiveResolved = (Resolve-Path -LiteralPath $VerifyOnly).ProviderPath
    $archivePath = [System.IO.Path]::GetFullPath($archiveResolved)
  } catch {
    [Console]::Error.WriteLine("Error: failed to resolve archive file '$VerifyOnly': $($_.Exception.Message)")
    exit 2
  }
} else {
  if ([string]::IsNullOrWhiteSpace($Destination)) {
    [Console]::Error.WriteLine('Error: -Destination is required.')
    exit 2
  }
  if (-not (Test-Path -LiteralPath $Destination -PathType Container)) {
    [Console]::Error.WriteLine("Error: destination directory not found: $Destination")
    exit 2
  }

  try {
    $destResolved = (Resolve-Path -LiteralPath $Destination).ProviderPath
    $destFull = [System.IO.Path]::GetFullPath($destResolved)
  } catch {
    [Console]::Error.WriteLine("Error: failed to resolve destination directory '$Destination': $($_.Exception.Message)")
    exit 2
  }

  $destTrimmed = $destFull.TrimEnd('\', '/')
  if ($destTrimmed.Equals($sourceTrimmed, $pathCmp) -or
      $destFull.StartsWith($sourcePrefix, $pathCmp)) {
    [Console]::Error.WriteLine("Error: destination directory cannot be equal to or inside source directory: $destFull")
    exit 2
  }

  $archiveFileName = ''
  if ($hasName) {
    if ([string]::IsNullOrWhiteSpace($Name)) {
      [Console]::Error.WriteLine('Error: -Name cannot be empty.')
      exit 2
    }
    $invalidChars = [System.IO.Path]::GetInvalidFileNameChars()
    if ($Name -eq '.' -or $Name -eq '..' -or
        $Name.IndexOf('/') -ge 0 -or $Name.IndexOf('\') -ge 0 -or
        $Name.IndexOf(':') -ge 0 -or $Name.Contains('..') -or
        $Name.IndexOfAny($invalidChars) -ge 0) {
      [Console]::Error.WriteLine("Error: invalid archive -Name value: $Name")
      exit 2
    }
    $archiveFileName = $Name
  } else {
    $sourceLeaf = Split-Path -Path $sourceTrimmed -Leaf
    if ([string]::IsNullOrWhiteSpace($sourceLeaf) -or $sourceLeaf.EndsWith(':')) {
      $sourceLeaf = 'backup'
    }
    $archiveFileName = "$sourceLeaf-$(Get-Date -Format 'yyyy-MM-dd').zip"
  }

  $archivePath = Join-Path -Path $destFull -ChildPath $archiveFileName
  if (Test-Path -LiteralPath $archivePath) {
    [Console]::Error.WriteLine("Error: archive already exists (refusing to overwrite): $archivePath")
    exit 2
  }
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

function Get-RelativeFileMap {
  param(
    [string]$RootDir
  )
  $trimmed = $RootDir.TrimEnd('\', '/')
  $prefix = if ([string]::IsNullOrEmpty($trimmed)) {
    [string]$sepChar
  } else {
    $trimmed + $sepChar
  }
  $map = New-Object 'System.Collections.Generic.Dictionary[string, string]' ([System.StringComparer]::Ordinal)
  $keys = New-Object 'System.Collections.Generic.List[string]'
  # Follow junctions the same way ZipFile.CreateFromDirectory does.
  $files = @([System.IO.Directory]::GetFiles($RootDir, '*', [System.IO.SearchOption]::AllDirectories) | ForEach-Object { [System.IO.FileInfo]$_ })
  foreach ($f in $files) {
    $full = $f.FullName
    if (-not $full.StartsWith($prefix, $pathCmp)) {
      throw "File '$full' is outside directory '$RootDir'."
    }
    $rel = $full.Substring($prefix.Length).Replace('\', '/')
    $map[$rel] = $full
    $keys.Add($rel)
  }
  $keys.Sort([System.StringComparer]::Ordinal)
  return [pscustomobject]@{
    Keys = $keys
    Map  = $map
  }
}

try {
  $sourceScan = Get-RelativeFileMap -RootDir $sourceFull
} catch {
  [Console]::Error.WriteLine("Error: failed to scan source directory '$sourceFull': $($_.Exception.Message)")
  exit 2
}

$fileCount = $sourceScan.Keys.Count

if ($DryRun -or $WhatIfPreference) {
  if ($hasVerifyOnly) {
    Write-Output "Dry-Run: would verify archive '$archivePath' against '$sourceFull' ($fileCount file(s))."
  } else {
    Write-Output "Dry-Run: would back up $fileCount file(s) from '$sourceFull' to '$archivePath' and verify."
  }
  exit 0
}

$tempDir = $null
$stagingArchive = $null
$verified = $false
$failureMessage = $null
$sizeBytes = [int64]0

try {
  $tempDir = Join-Path -Path ([System.IO.Path]::GetTempPath()) -ChildPath ('verified-backup-' + [guid]::NewGuid().ToString('N'))
  [void][System.IO.Directory]::CreateDirectory($tempDir)

  $targetToVerify = $archivePath
  if (-not $hasVerifyOnly) {
    if (-not $PSCmdlet.ShouldProcess($archivePath, "Create and verify backup of '$sourceFull' ($fileCount files)")) {
      exit 0
    }
    $stagingName = '.' + [System.IO.Path]::GetFileName($archivePath) + '.' + [guid]::NewGuid().ToString('N') + '.tmp'
    $stagingArchive = Join-Path -Path $destFull -ChildPath $stagingName
    [System.IO.Compression.ZipFile]::CreateFromDirectory(
      $sourceFull,
      $stagingArchive,
      [System.IO.Compression.CompressionLevel]::Optimal,
      $false,
      [System.Text.Encoding]::UTF8
    )
    $targetToVerify = $stagingArchive
  }

  $sizeBytes = [int64](Get-Item -LiteralPath $targetToVerify -Force).Length

  $restoreDir = Join-Path -Path $tempDir -ChildPath 'restore'
  [void][System.IO.Directory]::CreateDirectory($restoreDir)
  [System.IO.Compression.ZipFile]::ExtractToDirectory(
    $targetToVerify,
    $restoreDir,
    [System.Text.Encoding]::UTF8
  )

  $restoredScan = Get-RelativeFileMap -RootDir $restoreDir

  $mismatchReasons = New-Object 'System.Collections.Generic.List[string]'
  foreach ($rel in $sourceScan.Keys) {
    if (-not $restoredScan.Map.ContainsKey($rel)) {
      $mismatchReasons.Add("missing in archive: $rel")
      continue
    }
    $srcHash = (Get-FileHash -LiteralPath $sourceScan.Map[$rel] -Algorithm SHA256 -ErrorAction Stop).Hash
    $dstHash = (Get-FileHash -LiteralPath $restoredScan.Map[$rel] -Algorithm SHA256 -ErrorAction Stop).Hash
    if ($srcHash -ne $dstHash) {
      $mismatchReasons.Add("hash mismatch: $rel")
    }
  }
  foreach ($rel in $restoredScan.Keys) {
    if (-not $sourceScan.Map.ContainsKey($rel)) {
      $mismatchReasons.Add("extra in archive: $rel")
    }
  }

  if ($mismatchReasons.Count -gt 0) {
    $failureMessage = 'archive verification failed: ' + ($mismatchReasons.ToArray() -join '; ')
  } else {
    if (-not $hasVerifyOnly) {
      if (Test-Path -LiteralPath $archivePath) {
        throw "destination archive appeared concurrently: $archivePath"
      }
      [System.IO.File]::Move($stagingArchive, $archivePath)
      $stagingArchive = $null
      $sizeBytes = [int64](Get-Item -LiteralPath $archivePath -Force).Length
    }
    $verified = $true
  }
} catch {
  $failureMessage = "archive backup/verification failed: $($_.Exception.Message)"
} finally {
  if ($null -ne $tempDir -and (Test-Path -LiteralPath $tempDir)) {
    Remove-Item -LiteralPath $tempDir -Recurse -Force -ErrorAction SilentlyContinue
  }
  if ($null -ne $stagingArchive -and (Test-Path -LiteralPath $stagingArchive)) {
    Remove-Item -LiteralPath $stagingArchive -Force -ErrorAction SilentlyContinue
  }
}

if (-not $verified) {
  [Console]::Error.WriteLine("Error: $failureMessage")
  if ($Json) {
    $failedObj = [pscustomobject]@{
      Source    = $sourceFull
      Archive   = $archivePath
      FileCount = $fileCount
      SizeBytes = $sizeBytes
      Verified  = $false
      Status    = 'failed'
    }
    ConvertTo-AsciiJson -InputObject $failedObj
  }
  exit 1
}

$result = [pscustomobject]@{
  Source    = $sourceFull
  Archive   = $archivePath
  FileCount = $fileCount
  SizeBytes = $sizeBytes
  Verified  = $true
  Status    = 'verified'
}

if ($Json) {
  ConvertTo-AsciiJson -InputObject $result
  exit 0
}

$result
exit 0
