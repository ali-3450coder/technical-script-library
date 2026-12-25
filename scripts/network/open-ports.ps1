<#
.SYNOPSIS
  Lists listening TCP ports with their processes; can stop the process that holds a port.
.DESCRIPTION
  Ders   : lessons/2-security/13-acik-portlar.md
  Rehber : reference/network.md
  Kart   : scripts/network/open-ports.md
.PARAMETER Port
  Shows only this port. Required with -Close.
.PARAMETER Close
  Stops the process that listens on -Port, after confirmation.
.PARAMETER DryRun
  With -Close: shows what would be stopped and changes nothing. -WhatIf does the same.
.PARAMETER Json
  Prints the list as JSON.
.EXAMPLE
  .\open-ports.ps1
.EXAMPLE
  .\open-ports.ps1 -Port 8080 -Close -DryRun
#>
[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
param(
  [ValidateRange(1, 65535)][int]$Port,
  [switch]$Close,
  [switch]$DryRun,
  [switch]$Json
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Stopping these can crash or lock Windows.
$protected = 'Idle', 'System', 'Registry', 'smss', 'csrss', 'wininit', 'winlogon', 'services', 'lsass', 'svchost'

if ($Close -and -not $PSBoundParameters.ContainsKey('Port')) { throw '-Close requires -Port.' }
if ($Close -and $Json) { throw 'Use either -Close or -Json.' }

$filter = $PSBoundParameters.ContainsKey('Port')
# Load the module quietly; otherwise -WhatIf also reports its aliases.
$whatIf = $WhatIfPreference
$WhatIfPreference = $false
Import-Module NetTCPIP
$WhatIfPreference = $whatIf

$names = @{}
Get-Process | ForEach-Object { $names[[int]$_.Id] = $_.ProcessName }

$items = @(Get-NetTCPConnection -State Listen |
  Where-Object { -not $filter -or $_.LocalPort -eq $Port } |
  Sort-Object LocalPort, LocalAddress |
  ForEach-Object {
    [pscustomobject]@{
      Port    = [int]$_.LocalPort
      Address = $_.LocalAddress
      PID     = [int]$_.OwningProcess
      Process = $names[[int]$_.OwningProcess]
    }
  })

if ($Json) { ConvertTo-Json -InputObject $items -Compress; return }
if ($items.Count -eq 0) { Write-Output 'No listening TCP port found.'; return }
if (-not $Close) { $items | Format-Table -AutoSize; return }

$refused = $false
foreach ($owner in ($items | Sort-Object PID -Unique)) {
  $label = "$($owner.Process) (PID $($owner.PID))"
  if ($owner.PID -le 4 -or -not $owner.Process -or $owner.Process -in $protected) {
    Write-Warning "Refused: $label is a system process. Close the port with a firewall rule instead."
    $refused = $true
    continue
  }
  if ($DryRun) { Write-Output "Dry-Run: would stop $label on port $Port."; continue }
  if ($PSCmdlet.ShouldProcess($label, "Stop process listening on port $Port")) {
    Stop-Process -Id $owner.PID -Force -Confirm:$false
    Write-Output "Stopped $label."
  }
}
if ($refused) { exit 1 }
