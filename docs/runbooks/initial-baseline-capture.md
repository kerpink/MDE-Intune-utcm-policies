# Runbook: Initial Baseline Capture Procedure

**Document ID:** DOC-005
**Owner:** Endpoint Security Engineering
**Last Updated:** 2026-03-24

---

## Purpose

This runbook guides the engineer through capturing the initial "gold standard" baseline from the production tenant and committing it into the repository. Run this during Phase 2 of the implementation.

**Prerequisites:**
- Steps 1–3 of [auth-service-principal-guide.md](../setup/auth-service-principal-guide.md) completed
- `scripts/create-monitor.ps1` has been run
- `monitors/prod/monitor-registry.json` contains a valid `monitorId` and `baselineId`

---

## Step 1: Capture a Snapshot from the Prod Monitor

Run `snapshot-capture.yml` via `workflow_dispatch`:

1. Go to **Actions > Snapshot Capture > Run workflow**
2. Click **Run workflow**
3. Wait for the job to complete (up to 10 minutes)
4. Confirm `snapshots/{YYYY-MM-DD}/snapshot-prod.json` was committed

Alternatively, run the script directly:

```powershell
.\scripts\capture-snapshot.ps1 `
    -TenantId "YOUR-TENANT-ID" `
    -ClientId "YOUR-CLIENT-ID" `
    -ClientSecret "YOUR-CLIENT-SECRET" `
    -OutputPath ".\snapshots\$(Get-Date -Format 'yyyy-MM-dd')\snapshot-prod.json"
```

---

## Step 2: Parse Snapshot into Baseline JSON Files

The snapshot contains the current live configuration. Use it to populate the `properties` field of each baseline JSON file.

```powershell
# Load the snapshot
$snapshot = Get-Content ".\snapshots\$(Get-Date -Format 'yyyy-MM-dd')\snapshot-prod.json" | ConvertFrom-Json

# Find the resource you want to use as the baseline
# Example: antivirus policy
$antivirusResource = $snapshot.resources | Where-Object { $_.resourceType -eq 'antivirusPolicyWindows10SettingCatalog' }

# View the current properties
$antivirusResource.properties | ConvertTo-Json -Depth 5
```

For each of the 6 in-scope policies:
1. Locate the resource in the snapshot by `resourceType`
2. Review the current `properties` values
3. Make any adjustments to reflect the desired state (not just the current state)
4. Copy the properties into the corresponding `baselines/prod/endpoint-security/{file}.json`

---

## Step 3: Commit Baseline Files

```bash
git checkout -b feature/initial-baseline
git add baselines/prod/endpoint-security/
git commit -m "feat: populate initial baseline from snapshot [Phase 2]"
git push -u origin feature/initial-baseline
```

---

## Step 4: Open a PR to Trigger Validation

Open a PR from your feature branch to `main`. This triggers `validate-baseline.yml`:

1. Verify the schema check passes
2. Verify all `resourceType` values are in the approved whitelist
3. Review the PR comment — it shows the property diff against the current live UTCM baseline

---

## Step 5: Apply the Baseline to the Prod Monitor

After the PR is reviewed and merged to `main`, `apply-baseline.yml` runs automatically and PATCHes the `UTCM-PROD-EndpointSecurity` monitor with the new baseline.

Verify in Intune Admin Center:
- Navigate to **Endpoint Security > Overview**
- The UTCM monitor should show baseline applied within a few minutes of the PATCH

---

## Step 6: Wait for First Drift Cycle

UTCM monitors run at 6 AM, 12 PM, 6 PM, and 12 AM UTC. After the first run following baseline application:

- Check **GitHub Issues** for any `drift-incident` labels
- If no drift issues appear: the baseline matches the current tenant state
- If drift issues appear: review whether they represent unauthorized changes or settings that need to be adjusted in the baseline

---

## Troubleshooting

| Symptom | Likely Cause | Resolution |
|---|---|---|
| Snapshot job stays in `running` | Large tenant / many resources | Wait up to 30 minutes; check `errorDetails` via Graph Explorer |
| `validate-baseline` fails on schema | JSON syntax error or missing required field | Check error in PR comment; fix and push |
| Monitor PATCH returns 403 | Pipeline SP missing `ConfigurationMonitoring.ReadWrite.All` | Re-grant permission in Entra ID |
| All policies show as drifted after baseline applied | Baseline properties don't match current tenant values | Review snapshot and align baseline JSON properties |
