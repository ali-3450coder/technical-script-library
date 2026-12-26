<#
.SYNOPSIS
  Audits SSH server configuration and client private key permissions without modifying anything.
.DESCRIPTION
  Ders   : lessons/3-sysadmin/23-uzak-yonetim.md
  Rehber : reference/network.md
  Kart   : scripts/network/ssh-audit.md
.PARAMETER SshDir
  Client .ssh directory to inspect. Defaults to Join-Path $HOME '.ssh'.
.PARAMETER ConfigPath
  Path to sshd_config to audit. Defaults to Join-Path $env:ProgramData 'ssh\sshd_config'.
.PARAMETER Json
  Prints the full audit report as a compact ASCII-escaped JSON object.
  Cannot be combined with -DryRun or -WhatIf.
.PARAMETER DryRun
  Prints a dry-run notice without inspecting files or services. -WhatIf does the same.
.EXAMPLE
  .\ssh-audit.ps1
.EXAMPLE
  .\ssh-audit.ps1 -Json
.EXAMPLE
  .\ssh-audit.ps1 -SshDir C:\Temp\ssh-test -ConfigPath C:\Temp\sshd_config -Json
.EXAMPLE
  .\ssh-audit.ps1 -DryRun
.NOTES
  Exit codes:
    0  No warnings found (info or unchecked findings do not count as warnings).
    1  One or more security warnings were found, or PowerShell parameter-binding error.
    2  Invalid arguments or combining -Json with -DryRun/-WhatIf.
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
  [string]$SshDir = (Join-Path $HOME '.ssh'),
  [string]$ConfigPath = (Join-Path $env:ProgramData 'ssh\sshd_config'),
  [switch]$Json,
  [switch]$DryRun
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($Json -and ($DryRun -or $WhatIfPreference)) {
  [Console]::Error.WriteLine('Error: Use either -Json or -DryRun.')
  exit 2
}
if ([string]::IsNullOrWhiteSpace($SshDir)) {
  [Console]::Error.WriteLine('Error: -SshDir cannot be empty.')
  exit 2
}
if ([string]::IsNullOrWhiteSpace($ConfigPath)) {
  [Console]::Error.WriteLine('Error: -ConfigPath cannot be empty.')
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

function New-AuditFinding {
  param(
    [string]$Scope,
    [string]$Check,
    [string]$Status,
    [string]$Detail
  )
  return [pscustomobject]@{
    Scope  = $Scope
    Check  = $Check
    Status = $Status
    Detail = $Detail
  }
}

function Read-SshdConfigFile {
  param(
    [string]$FilePath,
    [hashtable]$Directives,
    [hashtable]$State,
    [int]$Depth = 0
  )
  if ($Depth -gt 4) { return }
  $lines = @(Get-Content -LiteralPath $FilePath -ErrorAction Stop)
  $baseDir = Split-Path -Path $FilePath -Parent
  foreach ($rawLine in $lines) {
    if ($null -eq $rawLine) { continue }
    $line = $rawLine.Trim()
    if ([string]::IsNullOrEmpty($line) -or $line.StartsWith('#')) { continue }

    $m = [regex]::Match($line, '^([A-Za-z][A-Za-z0-9_-]*)(?:\s*=\s*|\s+)(.+)$')
    if (-not $m.Success) { continue }
    $key = $m.Groups[1].Value.ToLowerInvariant()
    $val = $m.Groups[2].Value.Trim()

    # Stop at Match blocks: directives after Match are conditional, not global.
    if ($key -eq 'match') { break }

    if ($key -eq 'include') {
      $patterns = @($val -split '\s+' | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
      foreach ($rawPat in $patterns) {
        $pat = $rawPat.Trim('"', "'")
        if ($env:ProgramData) {
          $pat = $pat -replace '__PROGRAMDATA__', $env:ProgramData
        }
        $fullPat = if ([System.IO.Path]::IsPathRooted($pat)) {
          $pat
        } elseif ($baseDir) {
          Join-Path $baseDir $pat
        } else {
          $pat
        }
        $incFiles = @()
        try {
          $incFiles = @(Get-ChildItem -Path $fullPat -File -ErrorAction SilentlyContinue | Sort-Object Name)
        } catch {
          $State.UnreadableInclude = $true
          continue
        }
        foreach ($inc in $incFiles) {
          try {
            Read-SshdConfigFile -FilePath $inc.FullName -Directives $Directives -State $State -Depth ($Depth + 1)
          } catch {
            $State.UnreadableInclude = $true
          }
        }
      }
      continue
    }

    # OpenSSH uses first-match-wins semantics, so nothing after an unreadable Include can be trusted.
    if ($key -in @('passwordauthentication', 'permitrootlogin', 'pubkeyauthentication')) {
      if (-not $State.UnreadableInclude -and -not $Directives.ContainsKey($key)) {
        $cleanVal = $val.Trim('"', "'")
        $firstTok = ($cleanVal -split '\s+')[0].ToLowerInvariant()
        $Directives[$key] = $firstTok
      }
    }
  }
}

function Test-FirstLinePrivateKeyHeader {
  param([string]$FilePath)
  $reader = $null
  try {
    $reader = New-Object System.IO.StreamReader($FilePath, [System.Text.Encoding]::ASCII, $true)
    $firstLine = $reader.ReadLine()
    if ($null -eq $firstLine) { return $false }
    $matched = ($firstLine -match '^-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----\s*$')
    $firstLine = $null
    return $matched
  } finally {
    if ($null -ne $reader) {
      $reader.Dispose()
    }
  }
}

$findings = New-Object System.Collections.ArrayList
$customConfig = $PSBoundParameters.ContainsKey('ConfigPath')

# --- Server Audit ---
$configExists = $false
$configIsDir = $false
$configAccessError = $false
try {
  if (Test-Path -LiteralPath $ConfigPath -PathType Leaf -ErrorAction Stop) {
    $configExists = $true
  } elseif (Test-Path -LiteralPath $ConfigPath -PathType Container -ErrorAction Stop) {
    $configIsDir = $true
  }
} catch {
  $configAccessError = $true
}

if ($configAccessError) {
  foreach ($dName in @('PasswordAuthentication', 'PermitRootLogin', 'PubkeyAuthentication')) {
    [void]$findings.Add((New-AuditFinding -Scope 'Server' -Check $dName -Status 'unchecked' -Detail "Cannot access '$ConfigPath': permission denied."))
  }
} elseif ($configIsDir) {
  [void]$findings.Add((New-AuditFinding -Scope 'Server' -Check 'SshServer' -Status 'unchecked' -Detail "Expected file at '$ConfigPath', found a directory."))
} elseif (-not $configExists) {
  $sshdService = $null
  if (-not $customConfig) {
    $sshdService = Get-Service -Name 'sshd' -ErrorAction SilentlyContinue
  }
  if ($null -eq $sshdService) {
    [void]$findings.Add((New-AuditFinding -Scope 'Server' -Check 'SshServer' -Status 'info' -Detail 'SSH server not installed.'))
  } else {
    [void]$findings.Add((New-AuditFinding -Scope 'Server' -Check 'SshServer' -Status 'unchecked' -Detail "sshd service is installed, but '$ConfigPath' was not found."))
  }
} else {
  $directives = @{}
  $parseState = @{ UnreadableInclude = $false }
  $configReadOk = $true
  try {
    Read-SshdConfigFile -FilePath $ConfigPath -Directives $directives -State $parseState
  } catch {
    $configReadOk = $false
  }

  if (-not $configReadOk) {
    foreach ($dName in @('PasswordAuthentication', 'PermitRootLogin', 'PubkeyAuthentication')) {
      [void]$findings.Add((New-AuditFinding -Scope 'Server' -Check $dName -Status 'unchecked' -Detail "Cannot read '$ConfigPath': permission denied."))
    }
  } else {
    # 1. PasswordAuthentication
    if ($directives.ContainsKey('passwordauthentication')) {
      $v = $directives['passwordauthentication']
      if ($v -eq 'no') {
        [void]$findings.Add((New-AuditFinding -Scope 'Server' -Check 'PasswordAuthentication' -Status 'ok' -Detail 'PasswordAuthentication is disabled (no).'))
      } else {
        [void]$findings.Add((New-AuditFinding -Scope 'Server' -Check 'PasswordAuthentication' -Status 'warn' -Detail "PasswordAuthentication is '$v'; disable password authentication after verifying key login."))
      }
    } elseif ($parseState.UnreadableInclude) {
      [void]$findings.Add((New-AuditFinding -Scope 'Server' -Check 'PasswordAuthentication' -Status 'unchecked' -Detail 'PasswordAuthentication not set before an unreadable Include file.'))
    } else {
      [void]$findings.Add((New-AuditFinding -Scope 'Server' -Check 'PasswordAuthentication' -Status 'warn' -Detail 'PasswordAuthentication is not set (OpenSSH defaults to yes).'))
    }

    # 2. PermitRootLogin
    if ($directives.ContainsKey('permitrootlogin')) {
      $v = $directives['permitrootlogin']
      if ($v -eq 'no') {
        [void]$findings.Add((New-AuditFinding -Scope 'Server' -Check 'PermitRootLogin' -Status 'ok' -Detail 'PermitRootLogin is disabled (no).'))
      } elseif ($v -in @('prohibit-password', 'without-password', 'forced-commands-only')) {
        [void]$findings.Add((New-AuditFinding -Scope 'Server' -Check 'PermitRootLogin' -Status 'info' -Detail "PermitRootLogin is '$v' (password login disabled for root)."))
      } else {
        [void]$findings.Add((New-AuditFinding -Scope 'Server' -Check 'PermitRootLogin' -Status 'warn' -Detail "PermitRootLogin is '$v'; set to no or prohibit-password."))
      }
    } elseif ($parseState.UnreadableInclude) {
      [void]$findings.Add((New-AuditFinding -Scope 'Server' -Check 'PermitRootLogin' -Status 'unchecked' -Detail 'PermitRootLogin not set before an unreadable Include file.'))
    } else {
      [void]$findings.Add((New-AuditFinding -Scope 'Server' -Check 'PermitRootLogin' -Status 'info' -Detail 'PermitRootLogin is not set (OpenSSH defaults to prohibit-password).'))
    }

    # 3. PubkeyAuthentication
    if ($directives.ContainsKey('pubkeyauthentication')) {
      $v = $directives['pubkeyauthentication']
      if ($v -eq 'yes') {
        [void]$findings.Add((New-AuditFinding -Scope 'Server' -Check 'PubkeyAuthentication' -Status 'ok' -Detail 'PubkeyAuthentication is enabled (yes).'))
      } else {
        [void]$findings.Add((New-AuditFinding -Scope 'Server' -Check 'PubkeyAuthentication' -Status 'warn' -Detail "PubkeyAuthentication is '$v'; enable public key authentication."))
      }
    } elseif ($parseState.UnreadableInclude) {
      [void]$findings.Add((New-AuditFinding -Scope 'Server' -Check 'PubkeyAuthentication' -Status 'unchecked' -Detail 'PubkeyAuthentication not set before an unreadable Include file.'))
    } else {
      [void]$findings.Add((New-AuditFinding -Scope 'Server' -Check 'PubkeyAuthentication' -Status 'ok' -Detail 'PubkeyAuthentication is not set (OpenSSH defaults to yes).'))
    }
  }
}

# --- Client .ssh Audit ---
$sshDirExists = $false
$sshDirIsFile = $false
$sshDirAccessError = $false
try {
  if (Test-Path -LiteralPath $SshDir -PathType Container -ErrorAction Stop) {
    $sshDirExists = $true
  } elseif (Test-Path -LiteralPath $SshDir -PathType Leaf -ErrorAction Stop) {
    $sshDirIsFile = $true
  }
} catch {
  $sshDirAccessError = $true
}

if ($sshDirAccessError) {
  [void]$findings.Add((New-AuditFinding -Scope 'Client' -Check 'SshDirectory' -Status 'unchecked' -Detail "Cannot access '$SshDir': permission denied."))
} elseif ($sshDirIsFile) {
  [void]$findings.Add((New-AuditFinding -Scope 'Client' -Check 'SshDirectory' -Status 'warn' -Detail "Expected a directory at '$SshDir', found a file."))
} elseif (-not $sshDirExists) {
  [void]$findings.Add((New-AuditFinding -Scope 'Client' -Check 'SshDirectory' -Status 'info' -Detail "Client .ssh directory not found: $SshDir"))
} else {
  $currentUserSid = $null
  try {
    $currentUserSid = [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value
  } catch {
    $currentUserSid = $null
  }
  $allowedSids = @('S-1-5-18', 'S-1-5-32-544')
  if ($currentUserSid) { $allowedSids += $currentUserSid }

  $excludedNames = @(
    'known_hosts', 'known_hosts.old', 'config',
    'authorized_keys', 'authorized_keys2', 'environment', 'rc'
  )

  $files = $null
  $dirReadOk = $true
  try {
    $files = @(Get-ChildItem -LiteralPath $SshDir -File -Force -ErrorAction Stop | Sort-Object Name)
  } catch {
    $dirReadOk = $false
  }

  if (-not $dirReadOk) {
    [void]$findings.Add((New-AuditFinding -Scope 'Client' -Check 'SshDirectory' -Status 'unchecked' -Detail "Cannot list '$SshDir': permission denied."))
  } else {
    $keyFiles = New-Object System.Collections.ArrayList
    foreach ($f in $files) {
      $lowerName = $f.Name.ToLowerInvariant()
      if ($lowerName.EndsWith('.pub') -or ($lowerName -in $excludedNames)) {
        continue
      }
      if ($lowerName.StartsWith('id_')) {
        [void]$keyFiles.Add($f)
        continue
      }
      try {
        if (Test-FirstLinePrivateKeyHeader -FilePath $f.FullName) {
          [void]$keyFiles.Add($f)
        }
      } catch {
        [void]$findings.Add((New-AuditFinding -Scope 'Client' -Check ("Key:" + $f.Name) -Status 'unchecked' -Detail "Cannot inspect '$($f.Name)': permission denied."))
      }
    }

    if ($keyFiles.Count -eq 0) {
      [void]$findings.Add((New-AuditFinding -Scope 'Client' -Check 'PrivateKeys' -Status 'info' -Detail "No private key files found in '$SshDir'."))
    } else {
      foreach ($key in $keyFiles) {
        $acl = $null
        try {
          $acl = Get-Acl -LiteralPath $key.FullName -ErrorAction Stop
        } catch {
          [void]$findings.Add((New-AuditFinding -Scope 'Client' -Check ("Key:" + $key.Name) -Status 'unchecked' -Detail "Cannot read ACL for '$($key.Name)': permission denied."))
          continue
        }

        $unsafeIdentities = New-Object System.Collections.ArrayList
        foreach ($ace in @($acl.Access)) {
          if ($ace.AccessControlType -ne [System.Security.AccessControl.AccessControlType]::Allow) {
            continue
          }
          $idText = [string]$ace.IdentityReference.Value
          $sidVal = $null
          try {
            $sidVal = $ace.IdentityReference.Translate([System.Security.Principal.SecurityIdentifier]).Value
          } catch {
            $sidVal = $null
          }

          $isAllowed = $false
          if ($sidVal -and ($sidVal -in $allowedSids)) {
            $isAllowed = $true
          } elseif (-not $sidVal -and $idText -in @('NT AUTHORITY\SYSTEM', 'BUILTIN\Administrators')) {
            $isAllowed = $true
          }

          if (-not $isAllowed) {
            if (-not $unsafeIdentities.Contains($idText)) {
              [void]$unsafeIdentities.Add($idText)
            }
          }
        }

        if ($unsafeIdentities.Count -gt 0) {
          $who = ($unsafeIdentities.ToArray() -join ', ')
          [void]$findings.Add((New-AuditFinding -Scope 'Client' -Check ("Key:" + $key.Name) -Status 'warn' -Detail "Private key '$($key.Name)' grants access to: $who. Restrict ACL to the owner only."))
        } else {
          [void]$findings.Add((New-AuditFinding -Scope 'Client' -Check ("Key:" + $key.Name) -Status 'ok' -Detail "Private key '$($key.Name)' ACL is restricted to owner/administrators/SYSTEM."))
        }
      }
    }
  }
}

$findingArray = @($findings.ToArray())
$warnCount = (@($findingArray | Where-Object { $_.Status -eq 'warn' })).Count
$uncheckedCount = (@($findingArray | Where-Object { $_.Status -eq 'unchecked' })).Count
$overallStatus = if ($warnCount -gt 0) { 'warn' } else { 'ok' }

if ($Json) {
  $report = [pscustomobject]@{
    Status         = $overallStatus
    WarnCount      = $warnCount
    UncheckedCount = $uncheckedCount
    Findings       = [object[]]$findingArray
  }
  Write-Output (ConvertTo-AsciiJson -InputObject $report)
} else {
  # Five properties force list view. PowerShell 5.1 buffers table view, and the
  # exit statement below would discard the buffered rows.
  $findingArray | Select-Object Scope, Check, Status, Detail, @{
    Name       = 'Source'
    Expression = { if ($_.Scope -eq 'Server') { $ConfigPath } else { $SshDir } }
  }
}

if ($warnCount -gt 0) {
  exit 1
}
exit 0
