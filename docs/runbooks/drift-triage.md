# Runbook: Drift Triage Procedure

**Owner:** Endpoint Security Engineering
**Last Updated:** 2026-03-24

---

## Overview

When `drift-detection.yml` detects an active drift, it automatically:
1. Opens a GitHub Issue labeled `drift-incident`
2. Posts a Teams alert to the drift alert channel

This runbook describes how to triage and close a drift incident.

---

## Triage Steps

### Step 1: Read the GitHub Issue

Each drift issue contains:
- **Environment** (dev / test / prod)
- **Resource Type** (which policy was affected)
- **Resource Instance** (specific policy name)
- **Drifted Properties** table — the desired (baseline) value vs. current value

### Step 2: Determine if the Change Was Authorized

| Question | Yes → | No → |
|---|---|---|
| Was a CAB ticket approved for this change? | Authorized change — update baseline | Unauthorized — revert |
| Was the change made as an emergency fix? | Authorized — document and update baseline | Unauthorized — investigate and revert |
| Is the change accidental? | N/A | Revert immediately |

---

## If the Change Was UNAUTHORIZED

1. **Log into Intune Admin Center** and manually revert the affected policy setting to the desired value
2. **Document the incident** in the GitHub Issue comments (who reverted, when, root cause)
3. **Wait for next UTCM cycle** (up to 6 hours) — the issue will auto-close when drift `status` returns `fixed`
4. **File a security incident report** if the unauthorized change was external-facing or suspicious

---

## If the Change Was AUTHORIZED

The live policy is correct, but the baseline doesn't reflect it yet. Update the baseline:

1. **Create a feature branch** from `dev`:
   ```bash
   git checkout dev && git pull
   git checkout -b fix/update-baseline-for-drift-[issue-number]
   ```

2. **Edit the relevant baseline JSON** to reflect the authorized new value:
   ```json
   "properties": {
     "changedSetting": "new-authorized-value"
   }
   ```

3. **Open a PR** to `dev`:
   - Fill in the PR template
   - Set Change Type to `Drift Remediation`
   - Reference the drift GitHub Issue: `Closes #[issue-number]`
   - Attach proof of authorization (CAB ticket / change approval)

4. **Get 1 approval** → merge → `apply-baseline.yml` runs automatically

5. **Promote to test and prod** via the standard change flow

6. The original drift GitHub Issue will **auto-close** when UTCM reports `status: fixed`

---

## Priority Levels

| Label | Environment | Expected Response Time |
|---|---|---|
| `priority:high` | prod | Triage within 4 hours |
| `priority:medium` | test | Triage within 24 hours |
| `priority:medium` | dev | Triage within 48 hours |

---

## Escalation

- **Production unauthorized drift:** Escalate to Security Architect immediately
- **Multiple simultaneous drifts:** May indicate a broader configuration issue — escalate to IT Operations
- **Recurring drift on same setting:** Review if the setting is being overridden by another policy or GPO

---

## Auto-Close Behavior

`drift-detection.yml` runs every 6 hours and checks if previously open drift issues are still active.
- When UTCM reports `status: fixed` for a drift, the corresponding GitHub Issue is **automatically closed** with a resolution comment
- You do NOT need to manually close drift issues — the pipeline handles this
