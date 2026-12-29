<#
.SYNOPSIS
  Summarizes disk health, wear, partitions and free space.
.DESCRIPTION
  Ders   : lessons/5-hardware/38-disk-sagligi-bolum.md
  Rehber : reference/hardware.md
  Kart   : scripts/hardware/disk-health.md

  Never prints serial numbers. Values that cannot be read are "unchecked",
  never "ok". Read-only.
.PARAMETER WarnPercent
  Used space percentage that raises a warning, 1 to 100. Default 90.
.PARAMETER Json
  Prints one JSON object with Status and Disks.
.EXAMPLE
  .\disk-health.ps1
.NOTES
  Wear and temperature need an elevated terminal.
  Exit codes: 0 no problem, 1 runtime error, 2 invalid usage, 3 warning found,
  4 something could not be checked.
#>
[CmdletBinding()]
param(
  [int]$WarnPercent = 90,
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

function Format-Number {
  param([double]$Value)
  $Value.ToString('0.#', [Globalization.CultureInfo]::InvariantCulture)
}

if ($WarnPercent -lt 1 -or $WarnPercent -gt 100) { Stop-WithError "-WarnPercent must be between 1 and 100: $WarnPercent" }

function Get-DiskStatus {
  param([object]$Disk)
  if ($Disk.Health -notin @('Healthy', 'unchecked')) { return 'warning' }
  if ($Disk.WearPercent -ne 'unchecked' -and [int]$Disk.WearPercent -ge 90) { return 'warning' }
  if (@($Disk.Partitions | Where-Object { $_.UsedPercent -ge $WarnPercent }).Count -gt 0) { return 'warning' }
  if ($Disk.Health -eq 'unchecked') { return 'unchecked' }
  # Hard disks do not report wear, so a missing value is normal for them.
  if ($Disk.WearPercent -eq 'unchecked' -and $Disk.Type -ne 'HDD') { return 'unchecked' }
  return 'ok'
}

try {
  $physical = @(Get-PhysicalDisk | Sort-Object { [string]$_.DeviceId })
} catch {
  Stop-WithError "disks could not be read: $($_.Exception.Message)" 1
}

$disks = @(foreach ($d in $physical) {
    $bus = [string]$d.BusType
    $virtual = $bus -in @('Virtual', 'File Backed Virtual', 'Storage Spaces') -or $d.FriendlyName -match 'Virtual|VBOX|QEMU|VMware'
    $health = [string]$d.HealthStatus
    if ($virtual -or $health -in @('', 'Unknown')) { $health = 'unchecked' }

    $wear = 'unchecked'
    $temperature = 'unchecked'
    if (-not $virtual) {
      try {
        $counter = $d | Get-StorageReliabilityCounter
        if ($null -ne $counter.Wear) { $wear = [int]$counter.Wear }
        if ($counter.Temperature) { $temperature = [int]$counter.Temperature }
      } catch {
        Write-Verbose "Reliability counters could not be read: $($_.Exception.Message)"
      }
    }

    $partitions = @()
    if ([string]$d.DeviceId -match '^\d+$') {
      $partitions = @(Get-Partition -DiskNumber ([int]$d.DeviceId) -ErrorAction SilentlyContinue |
          Where-Object { [string]$_.DriveLetter -match '^[A-Za-z]$' } | ForEach-Object {
            $volume = Get-Volume -DriveLetter $_.DriveLetter -ErrorAction SilentlyContinue
            if ($volume -and $volume.Size -gt 0) {
              [pscustomobject]@{
                Mount       = "$($_.DriveLetter):"
                UsedPercent = [int][Math]::Round(100 * ($volume.Size - $volume.SizeRemaining) / $volume.Size)
                FreeGB      = [Math]::Round($volume.SizeRemaining / 1GB, 1)
              }
            }
          })
    }
    $type = [string]$d.MediaType
    $row = [pscustomobject]@{
      Disk         = [string]$d.DeviceId
      Model        = [string]$d.FriendlyName
      Type         = if ($type -in @('', 'Unspecified')) { 'unchecked' } else { $type }
      Bus          = $bus
      SizeGB       = [Math]::Round($d.Size / 1GB, 1)
      Health       = $health
      WearPercent  = $wear
      TemperatureC = $temperature
      Partitions   = $partitions
      Status       = ''
    }
    $row.Status = Get-DiskStatus $row
    $row
  })

$states = @($disks | ForEach-Object { $_.Status })
$status = if ($states -contains 'warning') { 'warning' } elseif ($states.Count -eq 0 -or $states -contains 'unchecked') { 'unchecked' } else { 'ok' }

if ($Json) {
  ConvertTo-AsciiJson ([pscustomobject]@{ Status = $status; Disks = $disks })
} else {
  if ($disks.Count -eq 0) { Write-Output 'No disk could be checked.' }
  foreach ($disk in $disks) {
    Write-Output "Disk $($disk.Disk): $($disk.Model)"
    Write-Output "  Type        : $($disk.Type) ($($disk.Bus)), $(Format-Number $disk.SizeGB) GB"
    Write-Output "  Health      : $($disk.Health)"
    Write-Output "  Wear        : $($disk.WearPercent)$(if ($disk.WearPercent -ne 'unchecked') { '%' })"
    Write-Output "  Temperature : $($disk.TemperatureC)$(if ($disk.TemperatureC -ne 'unchecked') { ' C' })"
    foreach ($p in $disk.Partitions) {
      Write-Output "  $($p.Mount) $($p.UsedPercent)% used, $(Format-Number $p.FreeGB) GB free"
    }
    Write-Output "  Status      : $($disk.Status)"
    Write-Output ''
  }
  Write-Output "Overall: $status"
  if ($status -eq 'unchecked') { Write-Output 'Run from an elevated terminal to read wear and temperature.' }
}
if ($status -eq 'warning') { exit 3 }
if ($status -eq 'unchecked') { exit 4 }
exit 0
