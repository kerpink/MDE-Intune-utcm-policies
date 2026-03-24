<#
.SYNOPSIS
    Triggers a UTCM configurationSnapshot job, polls until completion,
    and returns the download URL.

.DESCRIPTION
    Called by snapshot-capture.yml. Can also be run manually for ad-hoc snapshots.

.PARAMETER TenantId
    M365 tenant GUID.

.PARAMETER ClientId
    Pipeline Service Principal application ID.

.PARAMETER ClientSecret
    Pipeline Service Principal client secret.

.PARAMETER OutputPath
    Local path where the snapshot JSON file should be saved.

.EXAMPLE
    .\capture-snapshot.ps1 -TenantId "..." -ClientId "..." -ClientSecret "..." -OutputPath ".\snapshots\2026-03-01\snapshot-prod.json"
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$TenantId,

    [Parameter(Mandatory)]
    [string]$ClientId,

    [Parameter(Mandatory)]
    [string]$ClientSecret,

    [Parameter(Mandatory)]
    [string]$OutputPath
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

# ── Read baseline ID from registry ────────────────────────────────────────────
$registryPath = Join-Path $PSScriptRoot "..\monitors\prod\monitor-registry.json"
$registry = Get-Content $registryPath -Raw | ConvertFrom-Json
$baselineId = $registry.baselineId

if ($baselineId -like '*REPLACE*' -or [string]::IsNullOrWhiteSpace($baselineId)) {
    throw "baselineId not set in monitors/prod/monitor-registry.json. Run create-monitor.ps1 first."
}

# ── Check 12-job limit ────────────────────────────────────────────────────────
Write-Host "Checking existing snapshot jobs..." -ForegroundColor Cyan

$existingJobs = Invoke-RestMethod `
    -Method Get `
    -Uri "https://graph.microsoft.com/beta/admin/configurationManagement/configurationSnapshotJobs?`$orderby=createdDateTime asc" `
    -Headers $headers

if ($existingJobs.value.Count -ge 12) {
    $oldestId = $existingJobs.value[0].id
    Write-Host "12-job limit reached. Deleting oldest job: $oldestId" -ForegroundColor Yellow
    Invoke-RestMethod `
        -Method Delete `
        -Uri "https://graph.microsoft.com/beta/admin/configurationManagement/configurationSnapshotJobs/$oldestId" `
        -Headers $headers | Out-Null
}

# ── Create snapshot job ───────────────────────────────────────────────────────
$date = (Get-Date -Format 'yyyy-MM-dd')
$snapshotPayload = @{
    displayName = "UTCM-$($Environment.ToUpper())-EndpointSecurity-Snapshot-$date"
    description = "Configuration snapshot for $Environment environment — $date"
} | ConvertTo-Json

Write-Host "Creating snapshot job..." -ForegroundColor Cyan

$job = Invoke-RestMethod `
    -Method Post `
    -Uri "https://graph.microsoft.com/beta/admin/configurationManagement/configurationSnapshots/$baselineId/createSnapshot" `
    -Headers $headers `
    -Body $snapshotPayload

$jobId = $job.id
Write-Host "Snapshot job created: $jobId" -ForegroundColor Green

# ── Poll until complete ───────────────────────────────────────────────────────
Write-Host "Polling for job completion..." -ForegroundColor Cyan

$maxAttempts = 20
$attempt = 0

do {
    $attempt++
    Start-Sleep -Seconds 30

    $jobStatus = Invoke-RestMethod `
        -Method Get `
        -Uri "https://graph.microsoft.com/beta/admin/configurationManagement/configurationSnapshotJobs/$jobId" `
        -Headers $headers

    Write-Host "  Attempt $attempt/$maxAttempts — status: $($jobStatus.status)"

    if ($jobStatus.status -in 'succeeded', 'partiallySuccessful') {
        break
    }

    if ($jobStatus.status -eq 'failed') {
        Write-Error "Snapshot job failed: $($jobStatus.errorDetails -join ', ')"
        exit 1
    }

} while ($attempt -lt $maxAttempts)

if ($attempt -ge $maxAttempts) {
    Write-Error "Snapshot job did not complete within timeout."
    exit 1
}

# ── Download snapshot content ─────────────────────────────────────────────────
$resourceLocation = $jobStatus.resourceLocation
Write-Host "Downloading snapshot from: $resourceLocation" -ForegroundColor Cyan

$snapshotContent = Invoke-RestMethod `
    -Method Get `
    -Uri $resourceLocation `
    -Headers $headers

$outputDir = Split-Path $OutputPath -Parent
if (-not (Test-Path $outputDir)) {
    New-Item -ItemType Directory -Path $outputDir | Out-Null
}

$snapshotContent | ConvertTo-Json -Depth 20 | Set-Content $OutputPath -Encoding UTF8

Write-Host "Snapshot saved to: $OutputPath" -ForegroundColor Green
Write-Host "Job status: $($jobStatus.status)" -ForegroundColor Green
