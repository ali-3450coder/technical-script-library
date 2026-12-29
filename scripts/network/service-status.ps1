<#
.SYNOPSIS
  Reports the HTTP status and response time of web addresses.
.DESCRIPTION
  Ders   : lessons/4-workflow/28-json-api.md
  Rehber : reference/network.md
  Kart   : scripts/network/service-status.md

  Sends one GET request to each address and follows up to 5 redirects. An
  address without a scheme is tried with https.
.PARAMETER Url
  One or more addresses, separated by spaces.
.PARAMETER TimeoutSec
  Time limit for each address in seconds, 1 to 300. Default 10.
.PARAMETER Json
  Prints the results as a JSON array.
.EXAMPLE
  .\service-status.ps1 example.com https://github.com
.EXAMPLE
  .\service-status.ps1 example.com -TimeoutSec 5 -Json
.NOTES
  Exit codes: 0 every address answered with 2xx or 3xx, 1 at least one failed,
  2 invalid usage.
#>
[CmdletBinding()]
param(
  [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
  [string[]]$Url = @(),
  [int]$TimeoutSec = 10,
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

if ($Url.Count -eq 0) { Stop-WithError 'give at least one address.' }
if ($TimeoutSec -lt 1 -or $TimeoutSec -gt 300) { Stop-WithError "-TimeoutSec must be between 1 and 300: $TimeoutSec" }
$targets = @(foreach ($item in $Url) {
    $text = if ($item -match '^[A-Za-z][A-Za-z0-9+.-]*://') { $item } else { "https://$item" }
    $uri = $null
    if (-not [Uri]::TryCreate($text, [UriKind]::Absolute, [ref]$uri) -or $uri.Scheme -notin @('http', 'https')) {
      Stop-WithError "not a valid http or https address: $item"
    }
    $uri
  })

# Windows PowerShell 5.1 may not offer TLS 1.2 by default.
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
# An error page over the default 64 KB would hide its status code (value in KB).
[Net.HttpWebRequest]::DefaultMaximumErrorResponseLength = 1024

function Test-Address {
  param([Uri]$Address)
  $code = $null
  $problem = $null
  $response = $null
  $watch = [Diagnostics.Stopwatch]::StartNew()
  try {
    $request = [Net.WebRequest]::Create($Address)
    $request.Timeout = $TimeoutSec * 1000
    $request.MaximumAutomaticRedirections = 5
    $request.UserAgent = 'service-status'
    $response = $request.GetResponse()
    $code = [int]$response.StatusCode
  } catch {
    $web = $_.Exception.GetBaseException()
    if ($_.Exception.InnerException -is [Net.WebException]) { $web = $_.Exception.InnerException }
    if ($web -is [Net.WebException]) {
      if ($web.Response) { $response = $web.Response; $code = [int]$response.StatusCode }
      else {
        $problem = switch ([string]$web.Status) {
          'NameResolutionFailure' { 'dns' }
          'Timeout' { 'timeout' }
          'ConnectFailure' { 'connect' }
          'TrustFailure' { 'tls' }
          'SecureChannelFailure' { 'tls' }
          default { 'other' }
        }
      }
    } else { $problem = 'other' }
  } finally {
    $watch.Stop()
    if ($response) { $response.Close() }
  }
  [pscustomobject]@{
    Ok = ($null -ne $code -and $code -ge 200 -and $code -lt 400)
    Status = $code; TimeMs = [int]$watch.ElapsedMilliseconds; Error = $problem; Url = $Address.OriginalString
  }
}

$results = @(foreach ($target in $targets) { Test-Address $target })
$failed = @($results | Where-Object { -not $_.Ok }).Count
if ($Json) {
  ConvertTo-AsciiJson $results
} else {
  Write-Table $results
  Write-Output ''
  Write-Output "$($results.Count - $failed) of $($results.Count) addresses are up."
}
if ($failed -gt 0) { exit 1 }
exit 0
