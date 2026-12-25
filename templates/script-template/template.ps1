<#
.SYNOPSIS
  One-line description of the script.
.PARAMETER DryRun
  Prints a notice and exits without changing the system. -WhatIf does the same.
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
  [switch]$DryRun
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($DryRun -or $WhatIfPreference) { Write-Output 'Dry-Run: No system changes performed.'; return }

Write-Output 'Template OK.'
