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
.PARAMETER Yes
  With -Close: skips confirmation prompts for automation. Works under both -File and -Command.
.PARAMETER Json
  Prints the list as JSON.
.EXAMPLE
  .\open-ports.ps1
.EXAMPLE
  .\open-ports.ps1 -Port 8080 -Close -DryRun
.EXAMPLE
  .\open-ports.ps1 -Port 8080 -Close -Yes
.NOTES
  Exit codes:
    0  Success.
    1  One or more target processes were refused or failed to stop.
       PowerShell parameter-binding errors (such as an out-of-range -Port) also exit 1.
    2  Usage or confirmation error (invalid flag combination or non-interactive -Close without -Yes/-DryRun).
#>
[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
param(
  [ValidateRange(1, 65535)][int]$Port,
  [switch]$Close,
  [switch]$DryRun,
  [switch]$Yes,
  [switch]$Json
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function ConvertTo-AsciiJson {
  param([object]$InputObject)
  $rawJson = ConvertTo-Json -InputObject $InputObject -Compress -Depth 4
  return [System.Text.RegularExpressions.Regex]::Replace(
    $rawJson,
    '[^\x00-\x7F]',
    { param($m) '\u{0:x4}' -f [int][char]$m.Value[0] }
  )
}

# Stopping these can crash or lock Windows.
$protected = @(
  'Idle', 'System', 'Registry', 'smss', 'csrss', 'wininit', 'winlogon',
  'services', 'lsass', 'svchost', 'LsaIso', 'dwm', 'fontdrvhost',
  'sihost', 'Memory Compression', 'MsMpEng', 'spoolsv'
)

$filter = $PSBoundParameters.ContainsKey('Port')
if ($Close -and -not $filter) {
  [Console]::Error.WriteLine('Error: -Close requires -Port.')
  exit 2
}
if ($Close -and $Json) {
  [Console]::Error.WriteLine('Error: Use either -Close or -Json.')
  exit 2
}
if ($DryRun -and -not $Close) {
  [Console]::Error.WriteLine('Error: -DryRun requires -Close.')
  exit 2
}
if ($Yes -and -not $Close) {
  [Console]::Error.WriteLine('Error: -Yes requires -Close.')
  exit 2
}
if ($DryRun -and $Yes) {
  [Console]::Error.WriteLine('Error: Use either -DryRun or -Yes.')
  exit 2
}

# Load the module quietly; otherwise -WhatIf also reports its aliases.
$whatIf = $WhatIfPreference
try {
  $WhatIfPreference = $false
  Import-Module NetTCPIP
} finally {
  $WhatIfPreference = $whatIf
}

$queryParams = @{ State = 'Listen'; ErrorAction = 'Stop' }
if ($filter) { $queryParams.LocalPort = $Port }
try {
  $conns = @(Get-NetTCPConnection @queryParams)
} catch {
  if ($_.FullyQualifiedErrorId -like 'CmdletizationQuery_NotFound*' -or
      $_.CategoryInfo.Category -eq [System.Management.Automation.ErrorCategory]::ObjectNotFound) {
    $conns = @()
  } else {
    throw
  }
}

$names = @{}
$uniquePids = @($conns | Select-Object -ExpandProperty OwningProcess -Unique)
if ($uniquePids.Count -gt 0) {
  Get-Process -Id $uniquePids -ErrorAction SilentlyContinue | ForEach-Object {
    $names[[int]$_.Id] = $_.ProcessName
  }
}

$items = @($conns |
  Sort-Object LocalPort, LocalAddress |
  ForEach-Object {
    $procId = [int]$_.OwningProcess
    [pscustomobject]@{
      Port    = [int]$_.LocalPort
      Address = $_.LocalAddress
      PID     = $procId
      Process = $names[$procId]
    }
  })

if ($Json) { ConvertTo-AsciiJson -InputObject $items; return }
if ($items.Count -eq 0) { Write-Output 'No listening TCP port found.'; return }
if (-not $Close) { $items; return }

$confirmDisabled = ($ConfirmPreference -eq 'None') -or ($PSBoundParameters.ContainsKey('Confirm') -and -not $PSBoundParameters['Confirm'])
$refused = $false
foreach ($owner in ($items | Sort-Object PID -Unique)) {
  if ($owner.PID -le 4 -or ($owner.Process -and $owner.Process -in $protected)) {
    $label = if ($owner.Process) { "$($owner.Process) (PID $($owner.PID))" } else { "PID $($owner.PID)" }
    [Console]::Error.WriteLine("Refused: $label is a system process. Close the port with a firewall rule instead.")
    $refused = $true
    continue
  }
  if (-not $owner.Process) {
    [Console]::Error.WriteLine("Refused: PID $($owner.PID) could not be identified (process exited or access denied). Inspect it from an elevated terminal.")
    $refused = $true
    continue
  }
  $label = "$($owner.Process) (PID $($owner.PID))"
  if ($DryRun) { Write-Output "Dry-Run: would stop $label on port $Port."; continue }
  if (-not $Yes -and -not $WhatIfPreference -and -not $confirmDisabled -and ([Console]::IsInputRedirected -or -not [Environment]::UserInteractive)) {
    [Console]::Error.WriteLine('Error: Confirmation required in non-interactive mode. Pass -Yes or -DryRun.')
    exit 2
  }
  if (($Yes -and -not $WhatIfPreference) -or $PSCmdlet.ShouldProcess($label, "Stop process listening on port $Port")) {
    $live = Get-Process -Id $owner.PID -ErrorAction SilentlyContinue
    if (-not $live -or $live.ProcessName -ne $owner.Process) {
      [Console]::Error.WriteLine("Error: $label exited or PID was reused before stop.")
      $refused = $true
      continue
    }
    try {
      Stop-Process -Id $owner.PID -Force -Confirm:$false -ErrorAction Stop
      Write-Output "Stopped $label."
    } catch {
      [Console]::Error.WriteLine("Error: failed to stop ${label}: $($_.Exception.Message)")
      $refused = $true
    }
  }
}
if ($refused) { exit 1 }
