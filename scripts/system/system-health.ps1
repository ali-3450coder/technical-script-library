<#
.SYNOPSIS
  Reports the operating system and the free space on the system drive.
.DESCRIPTION
  Ders   : lessons/3-sysadmin/17-sistem-sagligi.md
  Rehber : reference/system.md
  Kart   : scripts/system/system-health.md
.PARAMETER Json
  Prints the health snapshot as compact JSON.
.PARAMETER DryRun
  Prints a dry-run notice without querying the system. -WhatIf does the same.
.EXAMPLE
  .\system-health.ps1
.EXAMPLE
  .\system-health.ps1 -Json
.EXAMPLE
  .\system-health.ps1 -DryRun
.NOTES
  Exit codes:
    0  Success.
    1  System drive unavailable or query error.
    2  Usage error (for example, combining -Json with -DryRun or -WhatIf).
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
  [switch]$Json,
  [switch]$DryRun
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($Json -and ($DryRun -or $WhatIfPreference)) {
  [Console]::Error.WriteLine('Error: Use either -Json or -DryRun.')
  exit 2
}
if ($DryRun -or $WhatIfPreference) {
  Write-Output 'Dry-Run: No system changes performed.'
  return
}

$os = (Get-CimInstance -ClassName Win32_OperatingSystem).Caption
$drive = if ($env:SystemDrive) { $env:SystemDrive } else { 'C:' }
try {
  $disk = [System.IO.DriveInfo]::new($drive)
} catch {
  [Console]::Error.WriteLine("Error: system drive '$drive' is unavailable: $($_.Exception.Message)")
  exit 1
}
if (-not $disk -or -not $disk.IsReady) {
  [Console]::Error.WriteLine("Error: system drive '$drive' is not ready.")
  exit 1
}
$freeGb = [Math]::Round($disk.AvailableFreeSpace / 1GB, 2)
$result = [pscustomobject]@{
  Timestamp = (Get-Date).ToString('o')
  OS        = $os
  FreeGB_C  = $freeGb
}
if ($Json) { $result | ConvertTo-Json -Compress } else { $result }
