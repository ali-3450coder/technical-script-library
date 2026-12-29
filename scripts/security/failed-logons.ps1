<#
.SYNOPSIS
  Reports failed logon attempts and totals them by account.
.DESCRIPTION
  Ders   : lessons/2-security/15-gunluk-kayitlari.md
  Rehber : reference/system.md
  Kart   : scripts/security/failed-logons.md

  Reads event 4625 from the Security log. Read-only.
.PARAMETER Hours
  How many hours to look back, 1 to 8760. Default 24.
.PARAMETER Top
  How many of the newest attempts to print, 1 or more. Default 20. Totals and
  JSON always cover every attempt.
.PARAMETER Json
  Prints one JSON object with Hours, Total, Accounts and Attempts.
.EXAMPLE
  .\failed-logons.ps1 -Hours 72
.NOTES
  Run from an elevated terminal.
  Exit codes: 0 success (also when nothing is found), 1 missing privilege or
  read error, 2 invalid usage.
#>
[CmdletBinding()]
param(
  [int]$Hours = 24,
  [int]$Top = 20,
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

if ($Hours -lt 1 -or $Hours -gt 8760) { Stop-WithError "-Hours must be between 1 and 8760: $Hours" }
if ($Top -lt 1) { Stop-WithError "-Top must be 1 or more: $Top" }

# Without privilege Get-WinEvent claims "no events found", so check access first.
try {
  $null = Get-WinEvent -ListLog Security
} catch {
  Stop-WithError 'the Security log could not be read. Run from an elevated terminal.' 1
}

$records = @()
try {
  $records = @(Get-WinEvent -FilterHashtable @{
      LogName = 'Security'; Id = 4625; StartTime = (Get-Date).AddHours(-$Hours)
    })
} catch {
  if ($_.FullyQualifiedErrorId -notlike 'NoMatchingEventsFound*') {
    Stop-WithError "the Security log could not be read: $($_.Exception.Message)" 1
  }
}

$attempts = @(foreach ($record in $records) {
    $data = @{}
    foreach ($node in ([xml]$record.ToXml()).Event.EventData.ChildNodes) {
      $data[$node.GetAttribute('Name')] = $node.InnerText
    }
    $user = $data['TargetUserName']
    if ([string]::IsNullOrEmpty($user) -or $user -eq '-') { $user = 'unknown' }
    $address = $data['IpAddress']
    if ([string]::IsNullOrEmpty($address) -or $address -eq '-') { $address = 'local' }
    # Windows often leaves the account empty for local checks; the program explains them.
    $program = [string]$data['ProcessName']
    $program = if ($program -in @('', '-')) { 'unknown' } else { $program.Substring($program.LastIndexOf('\') + 1) }
    [pscustomobject]@{
      Time      = $record.TimeCreated.ToString('yyyy-MM-dd HH:mm:ss', [Globalization.CultureInfo]::InvariantCulture)
      Account   = $user
      Source    = $address
      LogonType = $data['LogonType']
      Program   = $program
    }
  })
$attempts = @($attempts | Sort-Object Time -Descending)
$accounts = @($attempts | Group-Object Account | ForEach-Object {
    [pscustomobject]@{ Count = $_.Count; Account = $_.Name }
  } | Sort-Object @{ Expression = 'Count'; Descending = $true }, Account)

if ($Json) {
  ConvertTo-AsciiJson ([pscustomobject]@{
      Hours = $Hours; Total = $attempts.Count; Accounts = $accounts; Attempts = $attempts
    })
  exit 0
}
if ($attempts.Count -eq 0) { Write-Output "No failed logon recorded in the last $Hours hours."; exit 0 }
Write-Output "$($attempts.Count) failed logons in the last $Hours hours."
Write-Output ''
Write-Table $accounts
Write-Output ''
Write-Table @($attempts | Select-Object -First $Top)
