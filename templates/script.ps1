<#
.SYNOPSIS
  One-line description of the script.
.DESCRIPTION
  Copy this file into scripts/<topic>/<name>.ps1 and replace this note with real
  repo-relative links using "Ders : ...", "Rehber : ...", and "Kart : ...".
.PARAMETER DryRun
  Prints a notice and exits without changing the system. -WhatIf does the same.
.EXAMPLE
  .\script.ps1
.EXAMPLE
  .\script.ps1 -DryRun
.NOTES
  Exit codes: 0 success, 1 runtime error, 2 invalid usage.
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
  [switch]$DryRun
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($DryRun) {
  Write-Output 'Dry-Run: No system changes performed.'
  return
}

if ($PSCmdlet.ShouldProcess('target', 'Run template action')) {
  Write-Output 'Template OK.'
}
