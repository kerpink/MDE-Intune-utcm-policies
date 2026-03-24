<#
.SYNOPSIS
    Creates the UTCM-PROD-EndpointSecurity configurationMonitor and writes the
    monitorId and baselineId to monitors/prod/monitor-registry.json.

.DESCRIPTION
    Run this script ONCE during initial setup (Phase 1).
    After running, commit the updated monitor-registry.json to Git.

.PARAMETER TenantId
    M365 tenant GUID.

.PARAMETER ClientId
    Pipeline Service Principal application ID.

.PARAMETER ClientSecret
    Pipeline Service Principal client secret.

.EXAMPLE
    .\create-monitor.ps1 -TenantId "YOUR-TENANT-ID" -ClientId "YOUR-CLIENT-ID" -ClientSecret "YOUR-SECRET"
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

# ── Authenticate ─────────────────────────────────────────────────────────────
Write-Host "Authenticating to Microsoft Graph..." -ForegroundColor Cyan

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

Write-Host "Authenticated successfully." -ForegroundColor Green

# ── Load baseline files ───────────────────────────────────────────────────────
$baselineDir = Join-Path $PSScriptRoot "..\baselines\prod\endpoint-security"
$baselineFiles = Get-ChildItem -Path $baselineDir -Filter "*.json"

Write-Host "Loading $($baselineFiles.Count) baseline files from $baselineDir" -ForegroundColor Cyan

$resources = $baselineFiles | ForEach-Object {
    $content = Get-Content $_.FullName -Raw | ConvertFrom-Json
    @{
        displayName  = $content.displayName
        resourceType = $content.resourceType
        properties   = $content.properties
    }
}

# ── Build monitor payload ─────────────────────────────────────────────────────
$monitorName = 'UTCM-PROD-EndpointSecurity'

$payload = @{
    displayName              = $monitorName
    description              = "UTCM monitor for Intune Endpoint Security policies — production"
    mode                     = 'monitorOnly'
    status                   = 'active'
    monitorRunFrequencyInHours = 6
    baseline                 = @{
        displayName = "$monitorName Baseline"
        resources   = $resources
    }
} | ConvertTo-Json -Depth 10

# ── Create monitor ────────────────────────────────────────────────────────────
Write-Host "Creating monitor '$monitorName'..." -ForegroundColor Cyan

$monitor = Invoke-RestMethod `
    -Method Post `
    -Uri "https://graph.microsoft.com/beta/admin/configurationManagement/configurationMonitors" `
    -Headers $headers `
    -Body $payload

Write-Host "Monitor created successfully." -ForegroundColor Green
Write-Host "  Monitor ID  : $($monitor.id)"
Write-Host "  Baseline ID : $($monitor.baseline.id)"

# ── Update monitor-registry.json ──────────────────────────────────────────────
$registryPath = Join-Path $PSScriptRoot "..\monitors\prod\monitor-registry.json"
$registry = Get-Content $registryPath -Raw | ConvertFrom-Json

$registry.monitorId  = $monitor.id
$registry.baselineId = $monitor.baseline.id

$registry | ConvertTo-Json -Depth 5 | Set-Content $registryPath -Encoding UTF8

Write-Host ""
Write-Host "monitor-registry.json updated at: $registryPath" -ForegroundColor Green
Write-Host "NEXT STEP: Commit and push the updated monitor-registry.json to Git." -ForegroundColor Yellow
