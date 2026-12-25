<#
.SYNOPSIS
  Reports the operating system and the free space on C:.
.DESCRIPTION
  Ders   : dersler/3-sistem/17-sistem-sagligi.md
  Rehber : rehber/sistem-bilgisi.md
  Kart   : scripts/windows/maintenance/Get-SystemHealthSnapshot.md
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
  [switch]$Json,
  [switch]$DryRun
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if ($DryRun -or $WhatIfPreference) { Write-Output 'Dry-Run: No system changes performed.'; return }
$os = (Get-CimInstance -ClassName Win32_OperatingSystem).Caption
$disk = Get-CimInstance -ClassName Win32_LogicalDisk -Filter "DeviceID='C:'"
$freeGb = [Math]::Round($disk.FreeSpace / 1GB, 2)
$result = [pscustomobject]@{
  Timestamp = (Get-Date).ToString('o')
  OS        = $os
  FreeGB_C  = $freeGb
}
if ($Json) { $result | ConvertTo-Json -Compress } else { $result | Format-Table -AutoSize }
