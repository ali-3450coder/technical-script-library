<#
.SYNOPSIS
  Reports accounts with local administrator privileges.
.DESCRIPTION
  Ders   : lessons/2-security/11-kullanici-izin.md
  Rehber : reference/processes.md
  Kart   : scripts/security/admin-report.md
.PARAMETER Json
  Prints the administrator account list as compact JSON.
.PARAMETER DryRun
  Prints a dry-run notice without querying the system. -WhatIf does the same.
.EXAMPLE
  .\admin-report.ps1
.EXAMPLE
  .\admin-report.ps1 -Json
.EXAMPLE
  .\admin-report.ps1 -DryRun
.NOTES
  Exit codes:
    0  Success.
    1  Failed to query the local administrators group.
    2  Usage error (for example, combining -Json with -DryRun or -WhatIf).
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
  [switch]$Json,
  [switch]$DryRun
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

if ($Json -and ($DryRun -or $WhatIfPreference)) {
  [Console]::Error.WriteLine('Error: Use either -Json or -DryRun.')
  exit 2
}
if ($DryRun -or $WhatIfPreference) {
  Write-Output 'Dry-Run: No system changes performed.'
  return
}

$adminSid = 'S-1-5-32-544'

function Get-SidString {
  param([object]$SidObject)
  if ($null -eq $SidObject) { return '' }
  $valProp = $SidObject.PSObject.Properties['Value']
  if ($valProp -and $valProp.Value) { return [string]$valProp.Value }
  return [string]$SidObject
}

# Map local user accounts by SID so matching stays accurate for Microsoft and domain accounts.
$localUsers = @{}
try {
  foreach ($u in @(Get-LocalUser -ErrorAction Stop)) {
    $uSid = Get-SidString $u.SID
    if ($uSid) {
      $localUsers[$uSid] = [bool]$u.Enabled
    }
  }
} catch {
  try {
    foreach ($u in @(Get-CimInstance -ClassName Win32_UserAccount -Filter 'LocalAccount = TRUE' -ErrorAction Stop)) {
      if ($u.SID) {
        $localUsers[[string]$u.SID] = (-not [bool]$u.Disabled)
      }
    }
  } catch {
    # Non-fatal: Enabled defaults to $null when local user details cannot be queried.
  }
}

$items = @()
$queried = $false
$lastError = ''

# Primary: query by well-known SID so localized Windows group names never break the script.
try {
  $members = @(Get-LocalGroupMember -SID $adminSid -ErrorAction Stop)
  $items = @(foreach ($m in $members) {
    $sidVal = Get-SidString $m.SID
    $enabled = if ($sidVal -and $localUsers.ContainsKey($sidVal)) { $localUsers[$sidVal] } else { $null }
    [pscustomobject]@{
      Name    = [string]$m.Name
      Type    = if ($m.ObjectClass) { [string]$m.ObjectClass } else { 'Unknown' }
      Source  = if ($m.PrincipalSource) { [string]$m.PrincipalSource } else { 'Unknown' }
      Enabled = $enabled
    }
  })
  $queried = $true
} catch {
  $lastError = $_.Exception.Message
}

# Fallback 1: ADSI WinNT provider (handles orphaned/deleted SIDs that break Get-LocalGroupMember).
if (-not $queried) {
  try {
    $groupName = $null
    try {
      $groupName = (Get-LocalGroup -SID $adminSid -ErrorAction Stop).Name
    } catch {
      $ntName = (New-Object System.Security.Principal.SecurityIdentifier($adminSid)).Translate([System.Security.Principal.NTAccount]).Value
      $groupName = ($ntName -split '\\', 2)[-1]
    }
    if (-not $groupName) {
      throw "Could not resolve local administrators group name for SID $adminSid."
    }
    $adsiGroup = [ADSI]"WinNT://./$groupName,group"
    $adsiMembers = @($adsiGroup.Invoke('Members'))
    $items = @(foreach ($comObj in $adsiMembers) {
      $comType = $comObj.GetType()
      $rawName = [string]$comType.InvokeMember('Name', 'GetProperty', $null, $comObj, $null)
      $rawClass = [string]$comType.InvokeMember('Class', 'GetProperty', $null, $comObj, $null)
      $adsPath = [string]$comType.InvokeMember('AdsPath', 'GetProperty', $null, $comObj, $null)
      $sidVal = ''
      try {
        $sidBytes = $comType.InvokeMember('objectSid', 'GetProperty', $null, $comObj, $null)
        if ($null -ne $sidBytes) {
          $sidVal = (New-Object System.Security.Principal.SecurityIdentifier($sidBytes, 0)).Value
        }
      } catch {
        $sidVal = ''
      }

      $displayName = $rawName
      $resolved = $false
      if ($sidVal) {
        try {
          $displayName = (New-Object System.Security.Principal.SecurityIdentifier($sidVal)).Translate([System.Security.Principal.NTAccount]).Value
          $resolved = $true
        } catch {
          $displayName = $sidVal
        }
      } elseif ($adsPath -like 'WinNT://*') {
        $parts = @(($adsPath -replace '^WinNT://', '') -split '/')
        if ($parts.Count -ge 2) {
          $displayName = "$($parts[-2])\$($parts[-1])"
          $resolved = $true
        }
      }

      $source = 'Unknown'
      if ($displayName -like 'MicrosoftAccount\*') {
        $source = 'MicrosoftAccount'
      } elseif ($sidVal -and $localUsers.ContainsKey($sidVal)) {
        $source = 'Local'
      } elseif ($resolved) {
        $domainPart = ($displayName -split '\\', 2)[0]
        if ($domainPart -eq $env:COMPUTERNAME -or $domainPart -eq 'BUILTIN' -or $domainPart -eq 'NT AUTHORITY') {
          $source = 'Local'
        } elseif ($domainPart -eq 'AzureAD') {
          $source = 'AzureAD'
        } else {
          $source = 'ActiveDirectory'
        }
      }

      $enabled = if ($sidVal -and $localUsers.ContainsKey($sidVal)) { $localUsers[$sidVal] } else { $null }
      [pscustomobject]@{
        Name    = $displayName
        Type    = if ($rawClass) { $rawClass } else { 'Unknown' }
        Source  = $source
        Enabled = $enabled
      }
    })
    $queried = $true
  } catch {
    $lastError = $_.Exception.Message
  }
}

# Fallback 2: CIM Win32_GroupUser filtered by well-known SID.
if (-not $queried) {
  try {
    $cimGroup = Get-CimInstance -ClassName Win32_Group -Filter "LocalAccount = TRUE AND SID = '$adminSid'" -ErrorAction Stop
    if (-not $cimGroup) {
      throw "Local group with SID $adminSid not found."
    }
    $assoc = @(Get-CimAssociatedInstance -InputObject $cimGroup -Association Win32_GroupUser -ErrorAction Stop)
    $items = @(foreach ($member in $assoc) {
      $sidProp = $member.PSObject.Properties['SID']
      $sidVal = if ($sidProp -and $sidProp.Value) { [string]$sidProp.Value } else { '' }
      $captionProp = $member.PSObject.Properties['Caption']
      $nameProp = $member.PSObject.Properties['Name']
      $displayName = if ($captionProp -and $captionProp.Value) {
        [string]$captionProp.Value
      } elseif ($nameProp -and $nameProp.Value) {
        [string]$nameProp.Value
      } else {
        $sidVal
      }

      $cimClass = [string]$member.CimClass.CimClassName
      $objType = if ($cimClass -eq 'Win32_UserAccount') {
        'User'
      } elseif ($cimClass -eq 'Win32_Group') {
        'Group'
      } else {
        'Unknown'
      }

      $localProp = $member.PSObject.Properties['LocalAccount']
      $source = if ($displayName -like 'MicrosoftAccount\*') {
        'MicrosoftAccount'
      } elseif ($localProp -and [bool]$localProp.Value) {
        'Local'
      } elseif ($sidVal -and $localUsers.ContainsKey($sidVal)) {
        'Local'
      } else {
        'ActiveDirectory'
      }

      $disabledProp = $member.PSObject.Properties['Disabled']
      $enabled = if ($sidVal -and $localUsers.ContainsKey($sidVal)) {
        $localUsers[$sidVal]
      } elseif ($disabledProp -and $null -ne $disabledProp.Value) {
        (-not [bool]$disabledProp.Value)
      } else {
        $null
      }

      [pscustomobject]@{
        Name    = $displayName
        Type    = $objType
        Source  = $source
        Enabled = $enabled
      }
    })
    $queried = $true
  } catch {
    $lastError = $_.Exception.Message
  }
}

if (-not $queried) {
  [Console]::Error.WriteLine("Error: failed to query local administrators group ($adminSid): $lastError")
  exit 1
}

$items = @($items | Sort-Object Name)
if ($Json) {
  ConvertTo-AsciiJson -InputObject $items
  return
}
if ($items.Count -eq 0) {
  Write-Output 'No administrator accounts found.'
  return
}
$items
