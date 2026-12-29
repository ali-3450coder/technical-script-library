<#
.SYNOPSIS
  Lists the enabled firewall rules that allow inbound connections.
.DESCRIPTION
  Ders   : lessons/2-security/14-guvenlik-duvari.md
  Rehber : reference/network.md
  Kart   : scripts/security/firewall-report.md

  Warns first when a firewall profile is off. Read-only: no rule is changed.
.PARAMETER OpenOnly
  Shows only the rules that accept connections from any address.
.PARAMETER Json
  Prints one JSON object with DisabledProfiles and Rules.
.EXAMPLE
  .\firewall-report.ps1 -OpenOnly
.NOTES
  Run from an elevated terminal.
  Exit codes: 0 success, 1 missing privilege or read error.
#>
[CmdletBinding()]
param(
  [switch]$OpenOnly,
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

function Write-Table {
  param([object[]]$Rows)
  # Render to text here: "exit" would discard a table that is still buffered.
  ($Rows | Format-Table -AutoSize | Out-String -Width 220 -Stream) |
    Where-Object { $_.Trim() } | ForEach-Object { $_.TrimEnd() }
}

try {
  $store = @{ PolicyStore = 'ActiveStore' }
  $profiles = @(Get-NetFirewallProfile @store)
  # One bulk read per filter type; a query per rule would take minutes.
  $ports = @{}
  foreach ($f in Get-NetFirewallPortFilter @store) { $ports[$f.InstanceID] = $f }
  $addresses = @{}
  foreach ($f in Get-NetFirewallAddressFilter @store) { $addresses[$f.InstanceID] = $f }
  $rules = @(Get-NetFirewallRule @store -Direction Inbound -Action Allow -Enabled True)
} catch {
  Stop-WithError "firewall rules could not be read. Run from an elevated terminal. ($($_.Exception.Message))" 1
}

$disabled = @($profiles | Where-Object { [string]$_.Enabled -ne 'True' } | ForEach-Object { [string]$_.Name })
$rows = @(foreach ($rule in $rules) {
    $port = $ports[$rule.InstanceID]
    $address = $addresses[$rule.InstanceID]
    $remote = if ($address) { @($address.RemoteAddress) -join ',' } else { 'unchecked' }
    $open = $remote -eq 'Any'
    if ($OpenOnly -and -not $open) { continue }
    [pscustomobject]@{
      Open     = $open
      Protocol = if ($port) { [string]$port.Protocol } else { 'unchecked' }
      Port     = if ($port) { @($port.LocalPort) -join ',' } else { 'unchecked' }
      Profile  = [string]$rule.Profile
      Source   = $remote
      Name     = [string]$rule.DisplayName
    }
  })
$rows = @($rows | Sort-Object @{ Expression = 'Open'; Descending = $true }, Protocol, Port, Name, Profile, Source)

if ($Json) {
  ConvertTo-AsciiJson ([pscustomobject]@{ DisabledProfiles = $disabled; Rules = $rows })
  exit 0
}
if ($disabled.Count -gt 0) {
  Write-Output "WARNING: the firewall is OFF for: $($disabled -join ', ')"
  Write-Output ''
}
if ($rows.Count -eq 0) { Write-Output 'No matching inbound allow rule found.'; exit 0 }
Write-Table $rows
Write-Output ''
Write-Output "$($rows.Count) inbound allow rules, $(@($rows | Where-Object { $_.Open }).Count) open to any address."
