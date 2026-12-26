<#
.SYNOPSIS
  Reports a shareable, privacy-safe hardware inventory without requiring administrator privileges.
.DESCRIPTION
  Ders   : lessons/5-hardware/36-donanim-envanteri.md
  Rehber : reference/hardware.md
  Kart   : scripts/hardware/hardware-report.md
.PARAMETER Json
  Prints the hardware inventory as a compact ASCII-escaped JSON object.
  Cannot be combined with -DryRun or -WhatIf.
.PARAMETER DryRun
  Prints a dry-run notice without querying system hardware. -WhatIf does the same.
.EXAMPLE
  .\hardware-report.ps1
.EXAMPLE
  .\hardware-report.ps1 -Json
.EXAMPLE
  .\hardware-report.ps1 -DryRun
.NOTES
  Privacy guarantee:
    Strictly whitelists non-identifying hardware fields. Serial numbers, UUIDs,
    computer/host names, and usernames are never queried into the output.
    Unreadable fields are reported as 'unchecked' and never guessed.

  Exit codes:
    0  Success (including partial reports where restricted fields are 'unchecked').
    1  Unexpected runtime error or PowerShell parameter-binding error.
    2  Invalid usage (for example, combining -Json with -DryRun or -WhatIf).
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
  [switch]$Json,
  [switch]$DryRun
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($Json -and ($DryRun -or $WhatIfPreference)) {
  [Console]::Error.WriteLine('Error: Use either -Json or -DryRun.')
  exit 2
}
if ($DryRun -or $WhatIfPreference) {
  Write-Output 'Dry-Run: No system changes performed.'
  exit 0
}

function ConvertTo-AsciiJson {
  param([object]$InputObject)
  $rawJson = ConvertTo-Json -InputObject $InputObject -Compress -Depth 5
  return [System.Text.RegularExpressions.Regex]::Replace(
    $rawJson,
    '[^\x00-\x7F]',
    { param($m) '\u{0:x4}' -f [int][char]$m.Value[0] }
  )
}

function Get-SafeString {
  param([object]$Value)
  if ($null -eq $Value) { return 'unchecked' }
  $text = ([string]$Value).Trim()
  if ([string]::IsNullOrEmpty($text)) { return 'unchecked' }
  return $text
}

function Get-SafeProp {
  param(
    [object]$Obj,
    [string]$Name
  )
  if ($null -eq $Obj) { return $null }
  $prop = $Obj.PSObject.Properties[$Name]
  if ($null -eq $prop) { return $null }
  return $prop.Value
}

function Convert-MemoryFormFactor {
  param([object]$Code)
  if ($null -eq $Code) { return 'unchecked' }
  $n = 0
  if (-not [int]::TryParse([string]$Code, [ref]$n)) { return 'unchecked' }
  switch ($n) {
    0  { return 'Unknown' }
    1  { return 'Other' }
    2  { return 'SIP' }
    3  { return 'DIP' }
    4  { return 'ZIP' }
    5  { return 'SOJ' }
    6  { return 'Proprietary' }
    7  { return 'SIMM' }
    8  { return 'DIMM' }
    9  { return 'TSOP' }
    10 { return 'PGA' }
    11 { return 'RIMM' }
    12 { return 'SODIMM' }
    13 { return 'SRIMM' }
    14 { return 'SMD' }
    15 { return 'SSMP' }
    16 { return 'QFP' }
    17 { return 'TQFP' }
    18 { return 'SOIC' }
    19 { return 'LCC' }
    20 { return 'PLCC' }
    21 { return 'BGA' }
    22 { return 'FPBGA' }
    23 { return 'LGA' }
    default { return 'Unknown' }
  }
}

function Convert-StorageMediaType {
  param([object]$Code)
  if ($null -eq $Code) { return 'unchecked' }
  $n = 0
  if ([int]::TryParse([string]$Code, [ref]$n)) {
    switch ($n) {
      3 { return 'HDD' }
      4 { return 'SSD' }
      5 { return 'SCM' }
      default { return 'Unspecified' }
    }
  }
  return (Get-SafeString $Code)
}

function Convert-StorageBusType {
  param([object]$Code)
  if ($null -eq $Code) { return 'unchecked' }
  $n = 0
  if ([int]::TryParse([string]$Code, [ref]$n)) {
    switch ($n) {
      1  { return 'SCSI' }
      2  { return 'ATAPI' }
      3  { return 'ATA' }
      4  { return '1394' }
      5  { return 'SSA' }
      6  { return 'Fibre Channel' }
      7  { return 'USB' }
      8  { return 'RAID' }
      9  { return 'iSCSI' }
      10 { return 'SAS' }
      11 { return 'SATA' }
      12 { return 'SD' }
      13 { return 'MMC' }
      14 { return 'MAX' }
      15 { return 'File Backed Virtual' }
      16 { return 'Storage Spaces' }
      17 { return 'NVMe' }
      18 { return 'SCM' }
      19 { return 'UFS' }
      default { return 'Unknown' }
    }
  }
  return (Get-SafeString $Code)
}

function Resolve-VirtualizationFromStrings {
  param(
    [string]$Manufacturer,
    [string]$Model,
    [object]$HypervisorPresent
  )
  $combined = ("$Manufacturer $Model").Trim()
  if ($combined -match 'VMware') {
    return [pscustomobject]@{ IsVirtual = $true; Environment = 'Virtual (VMware)' }
  }
  if ($combined -match 'VirtualBox|innotek') {
    return [pscustomobject]@{ IsVirtual = $true; Environment = 'Virtual (VirtualBox)' }
  }
  if ($combined -match 'QEMU|KVM|Bochs|Red Hat|Standard PC') {
    return [pscustomobject]@{ IsVirtual = $true; Environment = 'Virtual (QEMU/KVM)' }
  }
  if ($Manufacturer -match 'Microsoft' -and $Model -match 'Virtual') {
    return [pscustomobject]@{ IsVirtual = $true; Environment = 'Virtual (Hyper-V)' }
  }
  if ($combined -match 'Parallels') {
    return [pscustomobject]@{ IsVirtual = $true; Environment = 'Virtual (Parallels)' }
  }
  if ($combined -match '\bXen\b') {
    return [pscustomobject]@{ IsVirtual = $true; Environment = 'Virtual (Xen)' }
  }
  if ($combined -match 'Virtual|OpenStack|Amazon EC2|Google Compute|HVM domU') {
    return [pscustomobject]@{ IsVirtual = $true; Environment = 'Virtual (VM)' }
  }
  if (-not [string]::IsNullOrWhiteSpace($combined)) {
    if ($HypervisorPresent -eq $true) {
      return [pscustomobject]@{ IsVirtual = $false; Environment = 'Physical (Hypervisor Active)' }
    }
    return [pscustomobject]@{ IsVirtual = $false; Environment = 'Physical' }
  }
  if ($HypervisorPresent -eq $true) {
    return [pscustomobject]@{ IsVirtual = $true; Environment = 'Virtual (Hypervisor)' }
  }
  return [pscustomobject]@{ IsVirtual = 'unchecked'; Environment = 'unchecked' }
}

function Get-VirtualizationSection {
  try {
    $cs = Get-CimInstance -ClassName Win32_ComputerSystem -Property Manufacturer, Model, HypervisorPresent -ErrorAction Stop | Select-Object -First 1
    if ($null -ne $cs) {
      $mfg = [string](Get-SafeProp $cs 'Manufacturer')
      $mdl = [string](Get-SafeProp $cs 'Model')
      $hyp = Get-SafeProp $cs 'HypervisorPresent'
      return (Resolve-VirtualizationFromStrings -Manufacturer $mfg -Model $mdl -HypervisorPresent $hyp)
    }
  } catch {
    # Fall through to read-only registry fallback below.
  }

  try {
    $biosReg = Get-ItemProperty -LiteralPath 'HKLM:\HARDWARE\DESCRIPTION\System\BIOS' -ErrorAction Stop
    $mfg = [string](Get-SafeProp $biosReg 'SystemManufacturer')
    $mdl = [string](Get-SafeProp $biosReg 'SystemProductName')
    if (-not [string]::IsNullOrWhiteSpace($mfg) -or -not [string]::IsNullOrWhiteSpace($mdl)) {
      return (Resolve-VirtualizationFromStrings -Manufacturer $mfg -Model $mdl -HypervisorPresent $null)
    }
  } catch {
    # Unreadable; report unchecked.
  }

  return [pscustomobject]@{
    IsVirtual   = 'unchecked'
    Environment = 'unchecked'
  }
}

function Get-CpuSection {
  try {
    $cpus = @(Get-CimInstance -ClassName Win32_Processor -Property Name, NumberOfCores, NumberOfLogicalProcessors, MaxClockSpeed -ErrorAction Stop)
    if ($cpus.Count -gt 0) {
      $cpuName = Get-SafeString (Get-SafeProp $cpus[0] 'Name')
      $coreSum = 0
      $logicalSum = 0
      $maxClock = 0
      foreach ($c in $cpus) {
        $nc = Get-SafeProp $c 'NumberOfCores'
        if ($null -ne $nc -and [int]$nc -gt 0) { $coreSum += [int]$nc }
        $nl = Get-SafeProp $c 'NumberOfLogicalProcessors'
        if ($null -ne $nl -and [int]$nl -gt 0) { $logicalSum += [int]$nl }
        $mc = Get-SafeProp $c 'MaxClockSpeed'
        if ($null -ne $mc -and [int]$mc -gt $maxClock) { $maxClock = [int]$mc }
      }
      return [pscustomobject]@{
        Name              = $cpuName
        Cores             = if ($coreSum -gt 0) { $coreSum } else { 'unchecked' }
        LogicalProcessors = if ($logicalSum -gt 0) { $logicalSum } else { 'unchecked' }
        MaxClockMHz       = if ($maxClock -gt 0) { $maxClock } else { 'unchecked' }
      }
    }
  } catch {
    # Fall through to read-only registry fallback below.
  }

  $regName = 'unchecked'
  $regClock = 'unchecked'
  $regLogical = 'unchecked'
  try {
    $cpuReg = Get-ItemProperty -LiteralPath 'HKLM:\HARDWARE\DESCRIPTION\System\CentralProcessor\0' -ErrorAction Stop
    $regName = Get-SafeString (Get-SafeProp $cpuReg 'ProcessorNameString')
    $mhz = Get-SafeProp $cpuReg '~MHz'
    if ($null -ne $mhz -and [int]$mhz -gt 0) {
      $regClock = [int]$mhz
    }
  } catch {
    # Keep unchecked.
  }
  try {
    $pc = [Environment]::ProcessorCount
    if ($pc -gt 0) { $regLogical = [int]$pc }
  } catch {
    # Keep unchecked.
  }

  return [pscustomobject]@{
    Name              = $regName
    Cores             = 'unchecked'
    LogicalProcessors = $regLogical
    MaxClockMHz       = $regClock
  }
}

function Get-MemorySection {
  $totalGb = 'unchecked'
  $slotsUsed = 'unchecked'
  $slotsTotal = 'unchecked'
  $maxCapacityGb = 'unchecked'
  $modules = New-Object System.Collections.ArrayList

  try {
    $cs = Get-CimInstance -ClassName Win32_ComputerSystem -Property TotalPhysicalMemory -ErrorAction Stop | Select-Object -First 1
    $totalBytes = Get-SafeProp $cs 'TotalPhysicalMemory'
    if ($null -ne $totalBytes -and [double]$totalBytes -gt 0) {
      $totalGb = [Math]::Round(([double]$totalBytes / 1GB), 2)
    }
  } catch {
    # Keep TotalGB as unchecked.
  }

  try {
    $rawMods = @(Get-CimInstance -ClassName Win32_PhysicalMemory -Property Capacity, ConfiguredClockSpeed, Speed, FormFactor -ErrorAction Stop)
    if ($rawMods.Count -gt 0) {
      foreach ($m in $rawMods) {
        $cap = Get-SafeProp $m 'Capacity'
        $capGb = if ($null -ne $cap -and [double]$cap -gt 0) {
          [Math]::Round(([double]$cap / 1GB), 2)
        } else {
          'unchecked'
        }
        $cfgSpeed = Get-SafeProp $m 'ConfiguredClockSpeed'
        $nomSpeed = Get-SafeProp $m 'Speed'
        $speedMhz = 'unchecked'
        if ($null -ne $cfgSpeed -and [int]$cfgSpeed -gt 0) {
          $speedMhz = [int]$cfgSpeed
        } elseif ($null -ne $nomSpeed -and [int]$nomSpeed -gt 0) {
          $speedMhz = [int]$nomSpeed
        }
        $ff = Convert-MemoryFormFactor (Get-SafeProp $m 'FormFactor')
        [void]$modules.Add([pscustomobject]@{
          CapacityGB = $capGb
          SpeedMHz   = $speedMhz
          FormFactor = $ff
        })
      }
      $slotsUsed = [int]$modules.Count
    }
  } catch {
    # Keep SlotsUsed as unchecked.
  }

  try {
    $arrays = @(Get-CimInstance -ClassName Win32_PhysicalMemoryArray -Property Use, MemoryDevices, MaxCapacity, MaxCapacityEx -ErrorAction Stop)
    $sysArrays = @($arrays | Where-Object { (Get-SafeProp $_ 'Use') -eq 3 })
    if ($sysArrays.Count -eq 0) { $sysArrays = $arrays }
    if ($sysArrays.Count -gt 0) {
      $devSum = 0
      $maxExKb = [double]0
      $maxLegacyKb = [double]0
      foreach ($a in $sysArrays) {
        $md = Get-SafeProp $a 'MemoryDevices'
        if ($null -ne $md -and [int]$md -gt 0) { $devSum += [int]$md }
        $ex = Get-SafeProp $a 'MaxCapacityEx'
        if ($null -ne $ex -and [double]$ex -gt 0) { $maxExKb += [double]$ex }
        $lg = Get-SafeProp $a 'MaxCapacity'
        if ($null -ne $lg -and [double]$lg -gt 0) { $maxLegacyKb += [double]$lg }
      }
      if ($devSum -gt 0) { $slotsTotal = [int]$devSum }
      if ($maxExKb -gt 0) {
        $maxCapacityGb = [Math]::Round(($maxExKb / 1MB), 2)
      } elseif ($maxLegacyKb -gt 0) {
        $maxCapacityGb = [Math]::Round(($maxLegacyKb / 1MB), 2)
      }
    }
  } catch {
    # Keep SlotsTotal and MaxCapacityGB as unchecked.
  }

  return [pscustomobject]@{
    TotalGB       = $totalGb
    SlotsUsed     = $slotsUsed
    SlotsTotal    = $slotsTotal
    MaxCapacityGB = $maxCapacityGb
    Modules       = [object[]]$modules.ToArray()
  }
}

function Get-DisksSection {
  $diskList = New-Object System.Collections.ArrayList

  try {
    $physDisks = @(Get-CimInstance -Namespace 'root\Microsoft\Windows\Storage' -ClassName MSFT_PhysicalDisk -Property FriendlyName, MediaType, Size, BusType -ErrorAction Stop)
    if ($physDisks.Count -gt 0) {
      foreach ($d in $physDisks) {
        $sz = Get-SafeProp $d 'Size'
        $sizeGb = if ($null -ne $sz -and [double]$sz -gt 0) {
          [Math]::Round(([double]$sz / 1GB), 2)
        } else {
          'unchecked'
        }
        [void]$diskList.Add([pscustomobject]@{
          Model         = Get-SafeString (Get-SafeProp $d 'FriendlyName')
          MediaType     = Convert-StorageMediaType (Get-SafeProp $d 'MediaType')
          SizeGB        = $sizeGb
          InterfaceType = Convert-StorageBusType (Get-SafeProp $d 'BusType')
        })
      }
      return ,([object[]]$diskList.ToArray())
    }
  } catch {
    # Fall through to Win32_DiskDrive.
  }

  try {
    $drives = @(Get-CimInstance -ClassName Win32_DiskDrive -Property Model, MediaType, Size, InterfaceType -ErrorAction Stop)
    foreach ($d in $drives) {
      $sz = Get-SafeProp $d 'Size'
      $sizeGb = if ($null -ne $sz -and [double]$sz -gt 0) {
        [Math]::Round(([double]$sz / 1GB), 2)
      } else {
        'unchecked'
      }
      [void]$diskList.Add([pscustomobject]@{
        Model         = Get-SafeString (Get-SafeProp $d 'Model')
        MediaType     = Get-SafeString (Get-SafeProp $d 'MediaType')
        SizeGB        = $sizeGb
        InterfaceType = Get-SafeString (Get-SafeProp $d 'InterfaceType')
      })
    }
    return ,([object[]]$diskList.ToArray())
  } catch {
    return 'unchecked'
  }
}

function Convert-RegistryVramBytes {
  param([object]$RawValue)
  if ($null -eq $RawValue) { return [double]0 }
  if ($RawValue -is [byte[]]) {
    if ($RawValue.Length -ge 8) {
      return [double][System.BitConverter]::ToUInt64($RawValue, 0)
    }
    if ($RawValue.Length -ge 4) {
      return [double][System.BitConverter]::ToUInt32($RawValue, 0)
    }
    return [double]0
  }
  try {
    $num = [double]$RawValue
    if ($num -gt 0) { return $num }
  } catch {
    return [double]0
  }
  return [double]0
}

function Get-RegistryGpuMap {
  $map = @{}
  $entries = New-Object System.Collections.ArrayList
  $paths = @(
    'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}\0*',
    'HKLM:\SYSTEM\ControlSet001\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}\0*'
  )
  foreach ($regPath in $paths) {
    $items = @()
    try {
      $items = @(Get-ItemProperty -Path $regPath -ErrorAction SilentlyContinue)
    } catch {
      continue
    }
    if ($items.Count -eq 0) { continue }
    foreach ($item in $items) {
      $desc = Get-SafeString (Get-SafeProp $item 'DriverDesc')
      if ($desc -eq 'unchecked') { continue }
      $qwBytes = Convert-RegistryVramBytes (Get-SafeProp $item 'HardwareInformation.qwMemorySize')
      if ($qwBytes -gt 0 -and (-not $map.ContainsKey($desc) -or $qwBytes -gt $map[$desc])) {
        $map[$desc] = $qwBytes
      }
      $drvVer = Get-SafeString (Get-SafeProp $item 'DriverVersion')
      [void]$entries.Add([pscustomobject]@{
        Name          = $desc
        DriverVersion = $drvVer
        VRAM_GB       = if ($qwBytes -gt 0) { [Math]::Round(($qwBytes / 1GB), 2) } else { 'unchecked' }
      })
    }
    if ($entries.Count -gt 0) { break }
  }
  return [pscustomobject]@{
    VramByName = $map
    Entries    = [object[]]$entries.ToArray()
  }
}

function Get-GpusSection {
  $regInfo = Get-RegistryGpuMap
  $regMap = $regInfo.VramByName
  $gpuList = New-Object System.Collections.ArrayList

  try {
    $vcs = @(Get-CimInstance -ClassName Win32_VideoController -Property Name, DriverVersion, AdapterRAM -ErrorAction Stop)
    foreach ($vc in $vcs) {
      $gpuName = Get-SafeString (Get-SafeProp $vc 'Name')
      $drvVer = Get-SafeString (Get-SafeProp $vc 'DriverVersion')
      $vramGb = 'unchecked'

      if ($gpuName -ne 'unchecked' -and $regMap.ContainsKey($gpuName) -and $regMap[$gpuName] -gt 0) {
        $vramGb = [Math]::Round(([double]$regMap[$gpuName] / 1GB), 2)
      } else {
        $adapterRam = Get-SafeProp $vc 'AdapterRAM'
        if ($null -ne $adapterRam) {
          $ramBytes = [double]$adapterRam
          # Win32_VideoController.AdapterRAM is a 32-bit uint32 capped at ~4 GiB (4293918720 = 0xFFF00000).
          if ($ramBytes -gt 0 -and $ramBytes -lt 4293918720) {
            $vramGb = [Math]::Round(($ramBytes / 1GB), 2)
          }
        }
      }

      [void]$gpuList.Add([pscustomobject]@{
        Name          = $gpuName
        DriverVersion = $drvVer
        VRAM_GB       = $vramGb
      })
    }
    return ,([object[]]$gpuList.ToArray())
  } catch {
    # Fall through to read-only registry entries when CIM is restricted.
  }

  if ($regInfo.Entries.Count -gt 0) {
    return ,([object[]]@($regInfo.Entries))
  }
  return 'unchecked'
}

function Get-MotherboardSection {
  try {
    $bb = Get-CimInstance -ClassName Win32_BaseBoard -Property Manufacturer, Product -ErrorAction Stop | Select-Object -First 1
    if ($null -ne $bb) {
      return [pscustomobject]@{
        Manufacturer = Get-SafeString (Get-SafeProp $bb 'Manufacturer')
        Product      = Get-SafeString (Get-SafeProp $bb 'Product')
      }
    }
  } catch {
    # Fall through to read-only registry fallback below.
  }

  try {
    $biosReg = Get-ItemProperty -LiteralPath 'HKLM:\HARDWARE\DESCRIPTION\System\BIOS' -ErrorAction Stop
    return [pscustomobject]@{
      Manufacturer = Get-SafeString (Get-SafeProp $biosReg 'BaseBoardManufacturer')
      Product      = Get-SafeString (Get-SafeProp $biosReg 'BaseBoardProduct')
    }
  } catch {
    return [pscustomobject]@{
      Manufacturer = 'unchecked'
      Product      = 'unchecked'
    }
  }
}

function Format-BiosDate {
  param([object]$RawDate)
  if ($null -eq $RawDate) { return 'unchecked' }
  if ($RawDate -is [datetime]) {
    return $RawDate.ToString('yyyy-MM-dd', [System.Globalization.CultureInfo]::InvariantCulture)
  }
  $text = ([string]$RawDate).Trim()
  if ([string]::IsNullOrEmpty($text)) { return 'unchecked' }
  [string[]]$formats = @('MM/dd/yyyy', 'M/d/yyyy', 'yyyy-MM-dd', 'yyyyMMdd')
  $parsed = [datetime]::MinValue
  if ([datetime]::TryParseExact(
    $text,
    $formats,
    [System.Globalization.CultureInfo]::InvariantCulture,
    [System.Globalization.DateTimeStyles]::None,
    [ref]$parsed
  )) {
    return $parsed.ToString('yyyy-MM-dd', [System.Globalization.CultureInfo]::InvariantCulture)
  }
  return $text
}

function Get-UefiSection {
  try {
    $bios = Get-CimInstance -ClassName Win32_BIOS -Property Manufacturer, SMBIOSBIOSVersion, ReleaseDate -ErrorAction Stop | Select-Object -First 1
    if ($null -ne $bios) {
      return [pscustomobject]@{
        Vendor      = Get-SafeString (Get-SafeProp $bios 'Manufacturer')
        Version     = Get-SafeString (Get-SafeProp $bios 'SMBIOSBIOSVersion')
        ReleaseDate = Format-BiosDate (Get-SafeProp $bios 'ReleaseDate')
      }
    }
  } catch {
    # Fall through to read-only registry fallback below.
  }

  try {
    $biosReg = Get-ItemProperty -LiteralPath 'HKLM:\HARDWARE\DESCRIPTION\System\BIOS' -ErrorAction Stop
    return [pscustomobject]@{
      Vendor      = Get-SafeString (Get-SafeProp $biosReg 'BIOSVendor')
      Version     = Get-SafeString (Get-SafeProp $biosReg 'BIOSVersion')
      ReleaseDate = Format-BiosDate (Get-SafeProp $biosReg 'BIOSReleaseDate')
    }
  } catch {
    return [pscustomobject]@{
      Vendor      = 'unchecked'
      Version     = 'unchecked'
      ReleaseDate = 'unchecked'
    }
  }
}

$report = [pscustomobject]@{
  Virtualization = Get-VirtualizationSection
  CPU            = Get-CpuSection
  Memory         = Get-MemorySection
  Disks          = Get-DisksSection
  GPUs           = Get-GpusSection
  Motherboard    = Get-MotherboardSection
  UEFI           = Get-UefiSection
}

if ($Json) {
  Write-Output (ConvertTo-AsciiJson -InputObject $report)
} else {
  # Nested sections stay objects for the pipeline, but print as readable text.
  $sections = @($report.PSObject.Properties | ForEach-Object { $_.Value })
  foreach ($item in @($sections | ForEach-Object { $_ })) {
    if ($item -isnot [System.Management.Automation.PSCustomObject]) { continue }
    $parts = foreach ($prop in $item.PSObject.Properties) {
      if ($prop.Value -is [array]) {
        $rows = foreach ($row in $prop.Value) {
          if ($row -is [System.Management.Automation.PSCustomObject]) {
            (@($row.PSObject.Properties | ForEach-Object { '{0} {1}' -f $_.Name, $_.Value }) -join ' ')
          } else { [string]$row }
        }
        '{0}: [{1}]' -f $prop.Name, (@($rows) -join '; ')
      } else {
        '{0}: {1}' -f $prop.Name, $prop.Value
      }
    }
    $text = @($parts) -join ' | '
    $item | Add-Member -MemberType ScriptMethod -Name ToString -Value { $text }.GetNewClosure() -Force
  }
  $report
}
exit 0
