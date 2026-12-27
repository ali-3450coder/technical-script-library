<#
.SYNOPSIS
  Runs a 5-layer read-only network diagnostic (interface, gateway, DNS, TCP, HTTP).
.DESCRIPTION
  Ders   : lessons/3-sysadmin/20-ag-teshisi.md
  Rehber : reference/network.md
  Kart   : scripts/network/net-diagnose.md
.PARAMETER TargetHost
  Target hostname or IP address to test. Defaults to 'example.com'.
.PARAMETER Port
  Target TCP/HTTP port between 1 and 65535. Defaults to 443.
.PARAMETER Scheme
  HTTP scheme for Layer 5 check ('http' or 'https'). Defaults to 'https'.
.PARAMETER TimeoutSec
  Per-layer timeout in seconds between 1 and 60. Defaults to 5.
.PARAMETER Json
  Prints the full diagnostic report as a compact ASCII-escaped JSON object.
  Cannot be combined with -DryRun or -WhatIf.
.PARAMETER DryRun
  Prints a dry-run notice without performing network checks. -WhatIf does the same.
.EXAMPLE
  .\net-diagnose.ps1
.EXAMPLE
  .\net-diagnose.ps1 -TargetHost yok.invalid -TimeoutSec 3
.EXAMPLE
  .\net-diagnose.ps1 -TargetHost 127.0.0.1 -Port 8080 -Scheme http -Json
.EXAMPLE
  .\net-diagnose.ps1 -DryRun
.NOTES
  Exit codes:
    0  All required layers succeeded (gateway ICMP warning is allowed).
    1  One or more layers failed (first failed layer is reported), or PowerShell parameter-binding error.
    2  Invalid arguments, out-of-range values, or combining -Json with -DryRun/-WhatIf.
#>
[CmdletBinding(SupportsShouldProcess = $true)]
param(
  [string]$TargetHost = 'example.com',
  [int]$Port = 443,
  [ValidateSet('http', 'https')][string]$Scheme = 'https',
  [int]$TimeoutSec = 5,
  [switch]$Json,
  [switch]$DryRun
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Test-ValidHost {
  param([string]$Value)
  if ([string]::IsNullOrWhiteSpace($Value)) { return $false }
  if ($Value.StartsWith('-')) { return $false }
  if ($Value.Length -gt 253) { return $false }
  if ($Value -match '\s') { return $false }
  $parsed = $null
  if ([System.Net.IPAddress]::TryParse($Value, [ref]$parsed)) {
    return $true
  }
  $hostRegex = '^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?(\.[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?)*\.?$'
  return ($Value -match $hostRegex)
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

function New-DiagStep {
  param(
    [int]$Layer,
    [string]$Name,
    [string]$Status,
    [int64]$DurationMs,
    [string]$Detail
  )
  return [pscustomobject]@{
    Layer      = $Layer
    Name       = $Name
    Status     = $Status
    DurationMs = $DurationMs
    Detail     = $Detail
  }
}

if ($Json -and ($DryRun -or $WhatIfPreference)) {
  [Console]::Error.WriteLine('Error: Use either -Json or -DryRun.')
  exit 2
}
if (-not (Test-ValidHost -Value $TargetHost)) {
  [Console]::Error.WriteLine("Error: invalid -TargetHost value: $TargetHost")
  exit 2
}
if ($Port -lt 1 -or $Port -gt 65535) {
  [Console]::Error.WriteLine("Error: -Port must be between 1 and 65535: $Port")
  exit 2
}
if ($TimeoutSec -lt 1 -or $TimeoutSec -gt 60) {
  [Console]::Error.WriteLine("Error: -TimeoutSec must be between 1 and 60: $TimeoutSec")
  exit 2
}

if ($DryRun -or $WhatIfPreference) {
  Write-Output 'Dry-Run: No system changes performed.'
  return
}

$timeoutMs = $TimeoutSec * 1000

function Test-InterfaceLayer {
  $sw = [System.Diagnostics.Stopwatch]::StartNew()
  $bestIp = $null
  $bestGw = $null
  $bestName = $null
  $fallbackIp = $null
  $fallbackName = $null

  try {
    $nics = [System.Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces()
    foreach ($nic in $nics) {
      if ($nic.OperationalStatus -ne [System.Net.NetworkInformation.OperationalStatus]::Up) { continue }
      if ($nic.NetworkInterfaceType -eq [System.Net.NetworkInformation.NetworkInterfaceType]::Loopback) { continue }
      if ($nic.NetworkInterfaceType -eq [System.Net.NetworkInformation.NetworkInterfaceType]::Tunnel) { continue }

      $props = $nic.GetIPProperties()
      $validIp = $null
      foreach ($ua in $props.UnicastAddresses) {
        $addr = $ua.Address
        if ($addr.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetwork) {
          $txt = $addr.IPAddressToString
          if (-not $txt.StartsWith('127.') -and -not $txt.StartsWith('169.254.')) {
            $validIp = $txt
            break
          }
        }
      }
      if ($null -eq $validIp) {
        foreach ($ua in $props.UnicastAddresses) {
          $addr = $ua.Address
          if ($addr.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetworkV6) {
            if (-not $addr.IsIPv6LinkLocal -and -not [System.Net.IPAddress]::IsLoopback($addr)) {
              $validIp = $addr.IPAddressToString
              break
            }
          }
        }
      }
      if ($null -eq $validIp) { continue }

      $gwIp = $null
      foreach ($gw in $props.GatewayAddresses) {
        $gAddr = $gw.Address
        if ($null -eq $gAddr) { continue }
        $gTxt = $gAddr.IPAddressToString
        if ($gTxt -and $gTxt -ne '0.0.0.0' -and $gTxt -ne '::') {
          $gwIp = $gTxt
          break
        }
      }

      if ($null -ne $gwIp) {
        $bestIp = $validIp
        $bestGw = $gwIp
        $bestName = $nic.Name
        break
      }
      if ($null -eq $fallbackIp) {
        $fallbackIp = $validIp
        $fallbackName = $nic.Name
      }
    }
  } catch {
    $bestIp = $null
  }

  if ($null -eq $bestIp -and $null -ne $fallbackIp) {
    $bestIp = $fallbackIp
    $bestName = $fallbackName
  }

  if ($null -eq $bestIp -and (Get-Command Get-NetIPConfiguration -ErrorAction SilentlyContinue)) {
    try {
      $cfgs = @(Get-NetIPConfiguration -ErrorAction SilentlyContinue)
      foreach ($cfg in $cfgs) {
        $v4 = $cfg.IPv4Address | Select-Object -First 1
        if ($null -ne $v4 -and $v4.IPAddress -and -not $v4.IPAddress.StartsWith('169.254.')) {
          $bestIp = $v4.IPAddress
          $bestName = $cfg.InterfaceAlias
          $gwObj = $cfg.IPv4DefaultGateway | Select-Object -First 1
          if ($null -ne $gwObj -and $gwObj.NextHop) {
            $bestGw = $gwObj.NextHop
          }
          break
        }
      }
    } catch {
      $bestIp = $null
    }
  }

  $sw.Stop()
  if ($null -ne $bestIp) {
    $detail = if ($null -ne $bestGw) {
      "Interface '$bestName' IP $bestIp, Gateway $bestGw."
    } else {
      "Interface '$bestName' IP $bestIp (no default gateway)."
    }
    return [pscustomobject]@{
      Step      = (New-DiagStep -Layer 1 -Name 'Interface' -Status 'ok' -DurationMs $sw.ElapsedMilliseconds -Detail $detail)
      GatewayIp = $bestGw
    }
  }

  return [pscustomobject]@{
    Step      = (New-DiagStep -Layer 1 -Name 'Interface' -Status 'fail' -DurationMs $sw.ElapsedMilliseconds -Detail 'No active network interface with a valid IP address.')
    GatewayIp = $null
  }
}

function Test-GatewayLayer {
  param([string]$GatewayIp)
  $sw = [System.Diagnostics.Stopwatch]::StartNew()
  if ([string]::IsNullOrWhiteSpace($GatewayIp)) {
    $sw.Stop()
    return (New-DiagStep -Layer 2 -Name 'Gateway' -Status 'skip' -DurationMs $sw.ElapsedMilliseconds -Detail 'No default gateway available.')
  }

  $ping = $null
  try {
    $ping = New-Object System.Net.NetworkInformation.Ping
    $reply = $ping.Send($GatewayIp, $timeoutMs)
    $sw.Stop()
    if ($reply.Status -eq [System.Net.NetworkInformation.IPStatus]::Success) {
      return (New-DiagStep -Layer 2 -Name 'Gateway' -Status 'ok' -DurationMs $sw.ElapsedMilliseconds -Detail "Gateway $GatewayIp replied ($($reply.RoundtripTime) ms).")
    }
    return (New-DiagStep -Layer 2 -Name 'Gateway' -Status 'warn' -DurationMs $sw.ElapsedMilliseconds -Detail "Gateway $GatewayIp did not reply ($($reply.Status)); continuing.")
  } catch {
    $sw.Stop()
    return (New-DiagStep -Layer 2 -Name 'Gateway' -Status 'warn' -DurationMs $sw.ElapsedMilliseconds -Detail "Gateway $GatewayIp ICMP ping unavailable or blocked; continuing.")
  } finally {
    if ($null -ne $ping) { $ping.Dispose() }
  }
}

function Test-DnsLayer {
  param([string]$HostName)
  $sw = [System.Diagnostics.Stopwatch]::StartNew()
  $parsed = $null
  if ([System.Net.IPAddress]::TryParse($HostName, [ref]$parsed)) {
    $ipText = $parsed.IPAddressToString
    $sw.Stop()
    return [pscustomobject]@{
      Step       = (New-DiagStep -Layer 3 -Name 'DNS' -Status 'ok' -DurationMs $sw.ElapsedMilliseconds -Detail "Literal IP address $ipText.")
      ResolvedIp = $ipText
    }
  }

  try {
    $task = [System.Net.Dns]::GetHostAddressesAsync($HostName)
    $finished = $task.Wait($timeoutMs)
    $sw.Stop()
    if (-not $finished) {
      return [pscustomobject]@{
        Step       = (New-DiagStep -Layer 3 -Name 'DNS' -Status 'fail' -DurationMs $sw.ElapsedMilliseconds -Detail "DNS resolution timed out after ${TimeoutSec}s.")
        ResolvedIp = $null
      }
    }
    $addrs = @($task.Result)
    if ($addrs.Count -eq 0) {
      return [pscustomobject]@{
        Step       = (New-DiagStep -Layer 3 -Name 'DNS' -Status 'fail' -DurationMs $sw.ElapsedMilliseconds -Detail 'DNS resolution failed.')
        ResolvedIp = $null
      }
    }
    $preferred = $addrs | Where-Object { $_.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetwork } | Select-Object -First 1
    if ($null -eq $preferred) { $preferred = $addrs[0] }
    $resolvedIp = $preferred.IPAddressToString
    $listed = @($addrs | ForEach-Object { $_.IPAddressToString } | Select-Object -Unique -First 4)
    return [pscustomobject]@{
      Step       = (New-DiagStep -Layer 3 -Name 'DNS' -Status 'ok' -DurationMs $sw.ElapsedMilliseconds -Detail "Resolved $HostName to $($listed -join ', ').")
      ResolvedIp = $resolvedIp
    }
  } catch {
    $sw.Stop()
    return [pscustomobject]@{
      Step       = (New-DiagStep -Layer 3 -Name 'DNS' -Status 'fail' -DurationMs $sw.ElapsedMilliseconds -Detail 'DNS resolution failed.')
      ResolvedIp = $null
    }
  }
}

function Test-TcpLayer {
  param(
    [string]$ResolvedIp,
    [int]$TargetPort
  )
  $sw = [System.Diagnostics.Stopwatch]::StartNew()
  if ([string]::IsNullOrWhiteSpace($ResolvedIp)) {
    $sw.Stop()
    return (New-DiagStep -Layer 4 -Name 'TCP' -Status 'skip' -DurationMs $sw.ElapsedMilliseconds -Detail 'Skipped because DNS resolution failed.')
  }

  $ipObj = [System.Net.IPAddress]::Parse($ResolvedIp)
  $displayHost = if ($ipObj.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetworkV6) {
    "[$ResolvedIp]"
  } else {
    $ResolvedIp
  }

  $client = $null
  $ar = $null
  try {
    $client = New-Object System.Net.Sockets.TcpClient($ipObj.AddressFamily)
    $ar = $client.BeginConnect($ipObj, $TargetPort, $null, $null)
    $waited = $ar.AsyncWaitHandle.WaitOne($timeoutMs, $false)
    if (-not $waited) {
      $sw.Stop()
      return (New-DiagStep -Layer 4 -Name 'TCP' -Status 'fail' -DurationMs $sw.ElapsedMilliseconds -Detail "TCP connection to ${displayHost}:${TargetPort} timed out after ${TimeoutSec}s.")
    }
    $client.EndConnect($ar)
    $sw.Stop()
    return (New-DiagStep -Layer 4 -Name 'TCP' -Status 'ok' -DurationMs $sw.ElapsedMilliseconds -Detail "Connected to ${displayHost}:${TargetPort}.")
  } catch {
    $sw.Stop()
    $err = $_.Exception
    while ($null -ne $err.InnerException) { $err = $err.InnerException }
    $codeProp = $err.PSObject.Properties['SocketErrorCode']
    $reason = if ($null -ne $codeProp -and $null -ne $codeProp.Value) {
      $codeProp.Value.ToString()
    } else {
      'ConnectionFailed'
    }
    return (New-DiagStep -Layer 4 -Name 'TCP' -Status 'fail' -DurationMs $sw.ElapsedMilliseconds -Detail "TCP connection to ${displayHost}:${TargetPort} failed ($reason).")
  } finally {
    if ($null -ne $ar -and $null -ne $ar.AsyncWaitHandle) {
      try { $ar.AsyncWaitHandle.Close() } catch {}
    }
    if ($null -ne $client) {
      try { $client.Close() } catch {}
    }
  }
}

function Test-HttpLayer {
  param(
    [string]$HostName,
    [int]$TargetPort,
    [string]$UrlScheme,
    [bool]$PrerequisiteOk
  )
  $sw = [System.Diagnostics.Stopwatch]::StartNew()
  if (-not $PrerequisiteOk) {
    $sw.Stop()
    return (New-DiagStep -Layer 5 -Name 'HTTP' -Status 'skip' -DurationMs $sw.ElapsedMilliseconds -Detail 'Skipped because previous layer failed.')
  }

  $urlHost = if ($HostName -match ':' -and -not $HostName.StartsWith('[')) {
    "[$HostName]"
  } else {
    $HostName
  }
  $uri = "${UrlScheme}://${urlHost}:${TargetPort}/"

  try {
    [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor [System.Net.SecurityProtocolType]::Tls12
  } catch {}

  $prevProgress = $ProgressPreference
  try {
    $ProgressPreference = 'SilentlyContinue'
    $resp = Invoke-WebRequest -Uri $uri -Method Head -TimeoutSec $TimeoutSec -UseBasicParsing -MaximumRedirection 0 -ErrorAction SilentlyContinue
    $sw.Stop()
    $code = [int]$resp.StatusCode
    return (New-DiagStep -Layer 5 -Name 'HTTP' -Status 'ok' -DurationMs $sw.ElapsedMilliseconds -Detail "HTTP $code from $uri.")
  } catch {
    $sw.Stop()
    $ex = $_.Exception
    $respProp = $ex.PSObject.Properties['Response']
    if ($null -ne $respProp -and $null -ne $respProp.Value) {
      $statusProp = $respProp.Value.PSObject.Properties['StatusCode']
      if ($null -ne $statusProp -and $null -ne $statusProp.Value) {
        $code = [int]$statusProp.Value
        return (New-DiagStep -Layer 5 -Name 'HTTP' -Status 'ok' -DurationMs $sw.ElapsedMilliseconds -Detail "HTTP $code from $uri.")
      }
    }
    $statusExProp = $ex.PSObject.Properties['Status']
    $reason = if ($null -ne $statusExProp -and $null -ne $statusExProp.Value) {
      $statusExProp.Value.ToString()
    } else {
      'RequestFailed'
    }
    return (New-DiagStep -Layer 5 -Name 'HTTP' -Status 'fail' -DurationMs $sw.ElapsedMilliseconds -Detail "HTTP request to $uri failed ($reason).")
  } finally {
    $ProgressPreference = $prevProgress
  }
}

$ifaceRes = Test-InterfaceLayer
$step1 = $ifaceRes.Step
$step2 = Test-GatewayLayer -GatewayIp $ifaceRes.GatewayIp
$dnsRes = Test-DnsLayer -HostName $TargetHost
$step3 = $dnsRes.Step
$step4 = Test-TcpLayer -ResolvedIp $dnsRes.ResolvedIp -TargetPort $Port
$tcpOk = ($step3.Status -eq 'ok') -and ($step4.Status -eq 'ok')
$step5 = Test-HttpLayer -HostName $TargetHost -TargetPort $Port -UrlScheme $Scheme -PrerequisiteOk $tcpOk

$steps = @($step1, $step2, $step3, $step4, $step5)
$failedStep = $steps | Where-Object { $_.Status -eq 'fail' } | Select-Object -First 1
$failedLayer = if ($null -ne $failedStep) { $failedStep.Name } else { $null }
$overallStatus = if ($null -eq $failedLayer) { 'ok' } else { 'fail' }
$hasWarn = (@($steps | Where-Object { $_.Status -eq 'warn' })).Count -gt 0

if ($null -eq $failedLayer) {
  $summary = if ($hasWarn) {
    'All required layers succeeded (gateway ICMP ping warned); connection is healthy.'
  } else {
    'All 5 layers succeeded; connection is healthy.'
  }
} else {
  switch ($failedLayer) {
    'Interface' { $summary = 'First failed layer: Interface. Check Wi-Fi, cable, airplane mode, or router.' }
    'Gateway'   { $summary = 'First failed layer: Gateway. Check local network connection, router, or VPN.' }
    'DNS'       { $summary = 'First failed layer: DNS. Check DNS server settings, VPN, or hostname spelling.' }
    'TCP'       { $summary = 'First failed layer: TCP. Check whether the remote port is listening or blocked by a firewall.' }
    'HTTP'      { $summary = 'First failed layer: HTTP. Check proxy settings, system clock/TLS certificate, or web server status.' }
    default     { $summary = "First failed layer: $failedLayer. Inspect network configuration." }
  }
}

if ($Json) {
  $report = [pscustomobject]@{
    Target      = $TargetHost
    Port        = $Port
    Scheme      = $Scheme
    Status      = $overallStatus
    FailedLayer = $failedLayer
    Summary     = $summary
    Steps       = $steps
  }
  Write-Output (ConvertTo-AsciiJson -InputObject $report)
} else {
  foreach ($s in $steps) {
    Write-Output ('{0}. {1,-9} [{2,-4}] {3,5} ms  {4}' -f $s.Layer, $s.Name, $s.Status.ToUpperInvariant(), $s.DurationMs, $s.Detail)
  }
  Write-Output "Summary: $summary"
}

if ($overallStatus -ne 'ok') {
  exit 1
}
exit 0
