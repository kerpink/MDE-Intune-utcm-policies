<#
.SYNOPSIS
    Archives existing drifts and monitoring results, then PATCHes a UTCM
    configurationMonitor with the current baseline JSON files.

.DESCRIPTION
    Called by apply-baseline.yml after a PR merge. Can also be run manually
    for emergency baseline updates.

    IMPORTANT: Updating a monitor baseline WIPES all prior drifts and
    monitoring results from the UTCM API. This script archives them first.

.PARAMETER TenantId
    M365 tenant GUID.

.PARAMETER ClientId
    Pipeline Service Principal application ID.

.PARAMETER ClientSecret
    Pipeline Service Principal client secret.

.EXAMPLE
    .\update-monitor-baseline.ps1 -TenantId "..." -ClientId "..." -ClientSecret "..."
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$TenantId,

    [Parameter(Mandatory)]
    [string]$ClientId,

    [Parameter(Mandatory)]
    [string]$ClientSecret
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# ── Authenticate ──────────────────────────────────────────────────────────────
Write-Host "Authenticating..." -ForegroundColor Cyan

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

# ── Read monitor ID ───────────────────────────────────────────────────────────
$registryPath = Join-Path $PSScriptRoot "..\monitors\prod\monitor-registry.json"
$registry = Get-Content $registryPath -Raw | ConvertFrom-Json
$monitorId = $registry.monitorId

if ($monitorId -like '*REPLACE*') {
    throw "monitorId not set in monitors/prod/monitor-registry.json. Run create-monitor.ps1 first."
}

# ── Archive existing drifts (CRITICAL — do before PATCH) ─────────────────────
Write-Host "Archiving active drifts before baseline update..." -ForegroundColor Yellow

$timestamp = (Get-Date -Format 'yyyy-MM-ddTHH-mm-ssZ')
$auditDir  = Join-Path $PSScriptRoot "..\docs\audit"

$drifts = Invoke-RestMethod `
    -Method Get `
    -Uri "https://graph.microsoft.com/beta/admin/configurationManagement/configurationDrifts?`$filter=monitorId eq '$monitorId'" `
    -Headers $headers

$driftsArchivePath = Join-Path $auditDir "drift-archive-$timestamp.json"
$drifts | ConvertTo-Json -Depth 10 | Set-Content $driftsArchivePath -Encoding UTF8
Write-Host "  Drifts archived to: $driftsArchivePath ($($drifts.value.Count) records)"

# ── Archive monitoring results ────────────────────────────────────────────────
Write-Host "Archiving monitoring results..." -ForegroundColor Yellow

$results = Invoke-RestMethod `
    -Method Get `
    -Uri "https://graph.microsoft.com/beta/admin/configurationManagement/configurationMonitoringResults?`$filter=monitorId eq '$monitorId'" `
    -Headers $headers

$resultsArchivePath = Join-Path $auditDir "monitoring-results-archive-$timestamp.json"
$results | ConvertTo-Json -Depth 10 | Set-Content $resultsArchivePath -Encoding UTF8
Write-Host "  Results archived to: $resultsArchivePath ($($results.value.Count) records)"

# ── Assemble updated baseline ─────────────────────────────────────────────────
Write-Host "Assembling baseline from JSON files..." -ForegroundColor Cyan

$baselineDir = Join-Path $PSScriptRoot "..\baselines\prod\endpoint-security"
$baselineFiles = Get-ChildItem -Path $baselineDir -Filter "*.json"

$resources = $baselineFiles | ForEach-Object {
    $content = Get-Content $_.FullName -Raw | ConvertFrom-Json
    @{
        displayName  = $content.displayName
        resourceType = $content.resourceType
        properties   = $content.properties
    }
}

$monitorName = $registry.monitorName

$payload = @{
    displayName = $monitorName
    mode        = 'monitorOnly'
    status      = 'active'
    baseline    = @{
        displayName = "$monitorName Baseline"
        resources   = $resources
    }
} | ConvertTo-Json -Depth 10

# ── PATCH monitor ─────────────────────────────────────────────────────────────
Write-Host "Applying updated baseline to monitor '$monitorId'..." -ForegroundColor Cyan

Invoke-RestMethod `
    -Method Patch `
    -Uri "https://graph.microsoft.com/beta/admin/configurationManagement/configurationMonitors/$monitorId" `
    -Headers $headers `
    -Body $payload | Out-Null

Write-Host "Baseline applied successfully." -ForegroundColor Green
Write-Host ""
Write-Host "NOTE: All prior drifts and monitoring results for this monitor have been cleared by the UTCM API." -ForegroundColor Yellow
Write-Host "Archives saved to docs/audit/ — commit these files to Git." -ForegroundColor Yellow
