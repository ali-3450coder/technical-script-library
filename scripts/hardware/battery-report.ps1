<#
.SYNOPSIS
  Summarizes battery wear in one line.
.DESCRIPTION
  Ders   : lessons/5-hardware/39-guc-pil-sicaklik.md
  Rehber : reference/hardware.md
  Kart   : scripts/hardware/battery-report.md

  Compares full charge capacity with design capacity. Never prints a serial
  number or computer name, and changes no setting.
.PARAMETER WarnPercent
  Wear percentage that raises a warning, 1 to 100. Default 30.
.PARAMETER Json
  Prints one JSON object with Status and Batteries.
.EXAMPLE
  .\battery-report.ps1
.NOTES
  Exit codes: 0 no problem, 1 runtime error, 2 invalid usage, 3 wear at or over
  the limit, 4 wear could not be checked, 5 no battery.
#>
[CmdletBinding()]
param(
  [int]$WarnPercent = 30,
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

function Read-Number {
  param([System.Xml.XmlNode]$Node, [string]$Name)
  $child = $Node.SelectSingleNode("*[local-name()='$Name']")
  $value = [int64]0
  if ($child -and [int64]::TryParse($child.InnerText, [ref]$value) -and $value -gt 0) { return $value }
  return 'unchecked'
}

$nodes = @()
if (@(Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue).Count -gt 0) {
  $file = Join-Path ([IO.Path]::GetTempPath()) ("battery-{0}.xml" -f [guid]::NewGuid().ToString('N'))
  try {
    $global:LASTEXITCODE = 0
    $null = powercfg /batteryreport /xml /output $file
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $file)) { throw 'powercfg could not create the battery report.' }
    $xml = New-Object System.Xml.XmlDocument
    $xml.Load($file)
    $nodes = @($xml.SelectNodes("//*[local-name()='Batteries']/*[local-name()='Battery']"))
    if ($nodes.Count -eq 0) { throw 'the battery report contains no battery.' }
  } catch {
    Stop-WithError $_.Exception.Message 1
  } finally {
    Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue
  }
}

if ($nodes.Count -eq 0) {
  if ($Json) { ConvertTo-AsciiJson ([pscustomobject]@{ Status = 'no-battery'; Batteries = @() }) }
  else { Write-Output 'No battery found.' }
  exit 5
}

$index = 0
$batteries = @(foreach ($node in $nodes) {
    $index++
    $design = Read-Number $node 'DesignCapacity'
    $full = Read-Number $node 'FullChargeCapacity'
    $wear = 'unchecked'
    $state = 'unchecked'
    if ($design -ne 'unchecked' -and $full -ne 'unchecked') {
      $wear = [Math]::Max(0, [Math]::Round(100 * (1 - $full / $design), 1))
      $state = if ($wear -ge $WarnPercent) { 'warning' } else { 'ok' }
    }
    [pscustomobject]@{
      Battery = $index; Design = $design; Full = $full; Unit = 'mWh'
      WearPercent = $wear; Cycles = (Read-Number $node 'CycleCount'); Status = $state
    }
  })
$states = @($batteries | ForEach-Object { $_.Status })
$status = if ($states -contains 'warning') { 'warning' } elseif ($states -contains 'unchecked') { 'unchecked' } else { 'ok' }

if ($Json) {
  ConvertTo-AsciiJson ([pscustomobject]@{ Status = $status; Batteries = $batteries })
} else {
  foreach ($b in $batteries) {
    $wearText = if ($b.WearPercent -eq 'unchecked') { 'unchecked' } else { "$(Format-Number $b.WearPercent)%" }
    Write-Output "Battery $($b.Battery): wear $wearText, full $($b.Full) / design $($b.Design) $($b.Unit), cycles $($b.Cycles), status $($b.Status)"
  }
}
if ($status -eq 'warning') { exit 3 }
if ($status -eq 'unchecked') { exit 4 }
exit 0
