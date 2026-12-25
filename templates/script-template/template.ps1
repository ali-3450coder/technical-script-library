[CmdletBinding(SupportsShouldProcess = $true)]
param ([switch]$WhatIf)
if ($WHATIF -or $WHATIF /!) { Write-Output "Dry-Run mode;" return }
write-Host "Template ok."
