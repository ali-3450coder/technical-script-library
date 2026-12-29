<#
.SYNOPSIS
  Lists the programs that start automatically with Windows.
.DESCRIPTION
  Ders   : lessons/2-security/12-surec-servis.md
  Rehber : reference/processes.md
  Kart   : scripts/security/startup-report.md

  Reads automatic services, Run keys and Startup folders, and scheduled tasks
  that run at boot or logon. Read-only.
.PARAMETER Source
  all (default), service, session or task.
.PARAMETER Json
  Prints one JSON object with Entries and Skipped.
.EXAMPLE
  .\startup-report.ps1 -Source session
.EXAMPLE
  .\startup-report.ps1 -Json
.NOTES
  Exit codes: 0 success, 1 no source could be read, 2 invalid usage.
#>
[CmdletBinding()]
param(
  [string]$Source = 'all',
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

if ($Source -notin @('all', 'service', 'session', 'task')) {
  Stop-WithError "-Source must be all, service, session or task: $Source"
}

function New-Entry {
  param([string]$Kind, [string]$Name, [string]$Command)
  if ([string]::IsNullOrWhiteSpace($Command)) { $Command = 'unknown' }
  [pscustomobject]@{ Source = $Kind; Name = $Name; Command = $Command.Trim() }
}

function Get-ServiceEntry {
  Get-CimInstance Win32_Service -Filter "StartMode='Auto'" | ForEach-Object {
    New-Entry 'service' $_.Name $_.PathName
  }
}

function Get-SessionEntry {
  $keys = @(
    'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run',
    'HKLM:\Software\Microsoft\Windows\CurrentVersion\RunOnce',
    'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run',
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run',
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\RunOnce'
  )
  foreach ($key in $keys) {
    if (-not (Test-Path -LiteralPath $key)) { continue }
    $item = Get-Item -LiteralPath $key
    foreach ($name in $item.GetValueNames()) {
      New-Entry 'session' $name ([string]$item.GetValue($name))
    }
  }
  foreach ($folder in @([Environment]::GetFolderPath('Startup'), [Environment]::GetFolderPath('CommonStartup'))) {
    if (-not $folder -or -not (Test-Path -LiteralPath $folder)) { continue }
    Get-ChildItem -LiteralPath $folder -File | Where-Object { $_.Name -ne 'desktop.ini' } | ForEach-Object {
      New-Entry 'session' $_.BaseName $_.FullName
    }
  }
}

function Get-TaskEntry {
  foreach ($task in Get-ScheduledTask) {
    if ([string]$task.State -eq 'Disabled') { continue }
    $starts = @($task.Triggers | Where-Object {
        $_ -and $_.Enabled -and $_.CimClass.CimClassName -in @('MSFT_TaskLogonTrigger', 'MSFT_TaskBootTrigger')
      })
    if ($starts.Count -eq 0) { continue }
    $commands = @($task.Actions | ForEach-Object {
        if ($_.CimClass.CimClassName -eq 'MSFT_TaskExecAction') { "$($_.Execute) $($_.Arguments)".Trim() }
        elseif ($_.CimClass.CimClassName -eq 'MSFT_TaskComHandlerAction') { "COM $($_.ClassId)" }
      })
    New-Entry 'task' "$($task.TaskPath)$($task.TaskName)" ($commands -join ' ; ')
  }
}

$readers = [ordered]@{
  service = { Get-ServiceEntry }
  session = { Get-SessionEntry }
  task    = { Get-TaskEntry }
}
$entries = New-Object 'System.Collections.Generic.List[object]'
$skipped = New-Object 'System.Collections.Generic.List[string]'
$readCount = 0
foreach ($kind in $readers.Keys) {
  if ($Source -ne 'all' -and $Source -ne $kind) { continue }
  try {
    $found = @(& $readers[$kind])
    foreach ($entry in $found) { $entries.Add($entry) }
    $readCount++
  } catch {
    $skipped.Add($kind)
    [Console]::Error.WriteLine("Skipped: $kind could not be read: $($_.Exception.Message)")
  }
}
if ($readCount -eq 0) { Stop-WithError 'no startup source could be read.' 1 }

$sorted = @($entries.ToArray() | Sort-Object Source, Name, Command)
if ($Json) {
  ConvertTo-AsciiJson ([pscustomobject]@{ Entries = $sorted; Skipped = $skipped.ToArray() })
  exit 0
}
if ($sorted.Count -eq 0) { Write-Output 'No startup entry found.'; exit 0 }
Write-Table $sorted
Write-Output ''
Write-Output "$($sorted.Count) startup entries."
