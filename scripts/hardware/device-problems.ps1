<#
.SYNOPSIS
  Lists connected devices with a driver or hardware problem.
.DESCRIPTION
  Ders   : lessons/5-hardware/40-aygit-surucu.md
  Rehber : reference/hardware.md
  Kart   : scripts/hardware/device-problems.md

  Explains the problem code and suggests a first step. Prints only the vendor
  and device ID, never the full device path. Read-only.
.PARAMETER Json
  Prints one JSON object with Status and Devices.
.EXAMPLE
  .\device-problems.ps1
.NOTES
  Exit codes: 0 no problem, 1 runtime error, 3 problem found.
#>
[CmdletBinding()]
param(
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

$codes = @{
  1  = @('Device is not configured correctly', 'Update the driver')
  3  = @('Driver is corrupted or memory is low', 'Reinstall the driver')
  9  = @('Hardware reports an invalid ID', 'Contact the hardware vendor')
  10 = @('Device cannot start', 'Update or reinstall the driver')
  12 = @('Not enough free resources', 'Disable the conflicting device or update the BIOS')
  14 = @('A restart is required', 'Restart the computer')
  16 = @('Resources could not be identified', 'Check the Resources tab in Device Manager')
  18 = @('Driver must be reinstalled', 'Reinstall the driver')
  19 = @('Registry entry is damaged', 'Reinstall the driver')
  21 = @('Windows is removing the device', 'Restart the computer')
  22 = @('Device is disabled', 'Enable it in Device Manager if you need it')
  24 = @('Device is missing or its driver is incomplete', 'Check the connection, then the driver')
  28 = @('Driver is not installed', 'Install the driver from the vendor')
  29 = @('Firmware gave no resources', 'Enable the device in BIOS or UEFI')
  31 = @('Driver could not be loaded', 'Update the driver')
  32 = @('Driver service is disabled', 'Reinstall the driver')
  37 = @('Driver failed to initialize', 'Reinstall the driver')
  38 = @('An old driver copy is still in memory', 'Restart the computer')
  39 = @('Driver is corrupted or missing', 'Reinstall the driver')
  43 = @('Device reported a failure', 'Reconnect it, then update the driver')
  45 = @('Device is not connected', 'Connect the device')
  48 = @('Driver is blocked for compatibility', 'Get a newer driver from the vendor')
  52 = @('Driver signature cannot be verified', 'Install a signed driver from the vendor')
}

try {
  $found = @(Get-CimInstance Win32_PnPEntity -Filter 'ConfigManagerErrorCode <> 0' | Where-Object { $_.Present -ne $false })
} catch {
  Stop-WithError "devices could not be read: $($_.Exception.Message)" 1
}

$devices = @(foreach ($d in $found) {
    $code = [int]$d.ConfigManagerErrorCode
    $known = $codes[$code]
    $id = [regex]::Match([string]$d.PNPDeviceID, '(VEN_[0-9A-Z]+&DEV|VID_[0-9A-F]+&PID)_[0-9A-F]+')
    $version = 'unknown'
    try {
      $data = (Get-PnpDeviceProperty -InstanceId $d.PNPDeviceID -KeyName 'DEVPKEY_Device_DriverVersion').Data
      if ($data) { $version = [string]$data }
    } catch {
      Write-Verbose "Driver version could not be read: $($_.Exception.Message)"
    }
    [pscustomobject]@{
      Name          = if ($d.Name) { [string]$d.Name } else { 'unknown' }
      Class         = if ($d.PNPClass) { [string]$d.PNPClass } else { 'unknown' }
      Id            = if ($id.Success) { $id.Value } else { 'unknown' }
      Code          = $code
      Meaning       = if ($known) { $known[0] } else { 'not in table' }
      FirstStep     = if ($known) { $known[1] } else { 'Look up the code in Device Manager' }
      DriverVersion = $version
    }
  })
$devices = @($devices | Sort-Object Code, Name, Id)
$status = if ($devices.Count -gt 0) { 'problem' } else { 'ok' }

if ($Json) {
  ConvertTo-AsciiJson ([pscustomobject]@{ Status = $status; Devices = $devices })
} elseif ($devices.Count -eq 0) {
  Write-Output 'No device problem found.'
} else {
  foreach ($d in $devices) {
    Write-Output "$($d.Name) [$($d.Class)]"
    Write-Output "  ID         : $($d.Id)"
    Write-Output "  Problem    : code $($d.Code), $($d.Meaning)"
    Write-Output "  First step : $($d.FirstStep)"
    Write-Output "  Driver     : $($d.DriverVersion)"
    Write-Output ''
  }
  Write-Output "$($devices.Count) devices with a problem."
}
if ($status -eq 'problem') { exit 3 }
exit 0
