<#
.SYNOPSIS
    Polls UTCM for active drifts and returns structured JSON output.

.DESCRIPTION
    Called by drift-detection.yml. Returns all active drifts from the
    production UTCM monitor.

.PARAMETER TenantId
    M365 tenant GUID.

.PARAMETER ClientId
    Pipeline Service Principal application ID.

.PARAMETER ClientSecret
    Pipeline Service Principal client secret.

.PARAMETER OutputPath
    Optional. Path to write the drift JSON output file.

.EXAMPLE
    .\poll-drifts.ps1 -TenantId "..." -ClientId "..." -ClientSecret "..."
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$TenantId,

    [Parameter(Mandatory)]
    [string]$ClientId,

    [Parameter(Mandatory)]
    [string]$ClientSecret,

    [string]$OutputPath = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# ── Authenticate ──────────────────────────────────────────────────────────────
$tokenBody = @{
    grant_type    = 'client_credentials'
    client_id     = $ClientId
    client_secret = $ClientSecret
    scope         = 'https://graph.microsoft.com/.default'
}

$tokenResponse = Invoke-RestMethod `
    -Method Post `
    -Uri "https://login.microsoftonline.com/$TenantId/oauth2/v2.0/token" `
    -Body $tokenBody

$headers = @{
    Authorization  = "Bearer $($tokenResponse.access_token)"
    'Content-Type' = 'application/json'
}

# ── Build filter (always scoped to prod monitor) ──────────────────────────────
$registryPath = Join-Path $PSScriptRoot "..\monitors\prod\monitor-registry.json"
$registry = Get-Content $registryPath -Raw | ConvertFrom-Json
$monitorId = $registry.monitorId

$filter = "status eq 'active'"
if ($monitorId -notlike '*REPLACE*') {
    $filter += " and monitorId eq '$monitorId'"
    Write-Host "Filtering drifts to prod monitor: $monitorId" -ForegroundColor Cyan
}

# ── Fetch drifts ──────────────────────────────────────────────────────────────
$encodedFilter = [uri]::EscapeDataString($filter)
$uri = "https://graph.microsoft.com/beta/admin/configurationManagement/configurationDrifts?`$filter=$encodedFilter&`$orderby=firstReportedDateTime desc"

Write-Host "Fetching active drifts..." -ForegroundColor Cyan
$response = Invoke-RestMethod -Method Get -Uri $uri -Headers $headers

$drifts = $response.value
Write-Host "Found $($drifts.Count) active drift(s)." -ForegroundColor $(if ($drifts.Count -gt 0) { 'Red' } else { 'Green' })

# ── Output ────────────────────────────────────────────────────────────────────
$output = @{
    polledAt     = (Get-Date -Format 'yyyy-MM-ddTHH:mm:ssZ')
    environment  = if ($Environment) { $Environment } else { 'all' }
    activeDrifts = $drifts.Count
    drifts       = $drifts
}

$json = $output | ConvertTo-Json -Depth 10

if ($OutputPath) {
    $outputDir = Split-Path $OutputPath -Parent
    if (-not (Test-Path $outputDir)) {
        New-Item -ItemType Directory -Path $outputDir | Out-Null
    }
    $json | Set-Content $OutputPath -Encoding UTF8
    Write-Host "Results written to: $OutputPath"
} else {
    Write-Output $json
}
