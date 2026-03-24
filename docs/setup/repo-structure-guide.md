# Repository Structure & Branching Strategy

**Document ID:** DOC-004
**Owner:** Endpoint Security Engineering
**Last Updated:** 2026-03-24

---

## Repository Structure

```
intune-utcm-policies/
├── .github/
│   ├── workflows/
│   │   ├── validate-baseline.yml       # Runs on every PR (posts diff preview)
│   │   ├── apply-baseline.yml          # Runs on merge to main
│   │   ├── dry-run.yml                 # Manual: preview changes before merging
│   │   ├── drift-detection.yml         # Scheduled 4x/day
│   │   ├── snapshot-capture.yml        # Monthly + on-demand
│   │   ├── doc-generation.yml          # Runs on push to main
│   │   ├── audit-log.yml               # Called by apply-baseline
│   │   └── monitor-health-report.yml   # Weekly Monday 8 AM UTC
│   ├── CODEOWNERS                      # Enforced reviewer requirements
│   └── pull_request_template.md        # 7-field change request form
├── baselines/
│   └── prod/endpoint-security/         # 6 JSON baseline files
├── monitors/
│   └── prod/monitor-registry.json      # monitorId and baselineId for prod
├── schemas/
│   └── baseline-schema.json            # JSON Schema Draft-07
├── scripts/
│   ├── create-monitor.ps1              # One-time setup
│   ├── capture-snapshot.ps1            # Called by snapshot-capture.yml
│   ├── update-monitor-baseline.ps1     # Called by apply-baseline.yml
│   ├── poll-drifts.ps1                 # Called by drift-detection.yml
│   └── generate-policy-docs.ps1        # Called by doc-generation.yml
├── docs/
│   ├── architecture/ADR-001-utcm-adoption.md
│   ├── setup/                          # Auth guide, capacity plan, this file
│   ├── runbooks/                       # Initial capture, drift triage
│   ├── audit/change-log.md             # Auto-appended on every merge
│   ├── policy-catalog/                 # Auto-generated on prod merge
│   └── reports/                        # Weekly health reports (auto-generated)
└── snapshots/                          # Monthly UTCM snapshots (auto-committed)
```

---

## Branch Architecture

Single production environment. All changes flow through a pull request to `main`.

| Branch | Environment | Monitor | Approvals Required |
|---|---|---|---|
| `main` | Production | UTCM-PROD-EndpointSecurity | 2 (Security Architect mandatory) |

---

## Branch Protection Configuration

Configure in **GitHub > Settings > Branches** for `main`:

- [x] Require a pull request before merging
- [x] Require status checks to pass (`validate-baseline`)
- [x] Require branches to be up to date before merging
- [x] Require signed commits
- [x] Require 2 approvals (Security Architect mandatory via CODEOWNERS)
- [x] Dismiss stale PR approvals when new commits are pushed
- [x] Do not allow bypassing the above settings
- [x] Restrict who can push directly to `main`

---

## Standard Change Flow

```
1. Engineer creates feature branch from main
   git checkout main && git pull
   git checkout -b feature/[description]

2. Edit baseline JSON under baselines/prod/endpoint-security/

3. Optional: run dry-run.yml via workflow_dispatch
   - Preview property-level diff against current live UTCM baseline
   - No PATCH issued

4. Open PR to main
   - Complete all PR template fields
   - validate-baseline check runs automatically
   - PR comment shows property diff table for reviewer context

5. 2 approvals (Security Architect mandatory) → merge

6. apply-baseline.yml runs:
   - Archives drifts + monitoring results to docs/audit/
   - PATCHes UTCM-PROD-EndpointSecurity monitor
   - Appends entry to docs/audit/change-log.md
   - doc-generation.yml regenerates policy catalog

7. Monitor the next 6-hour drift cycle
   - Confirmed by absence of new drift-incident GitHub Issues
```

---

## File Naming Conventions

| File Type | Convention | Example |
|---|---|---|
| Baseline JSON | `{policy-description}-{platform}.json` | `antivirus-windows10.json` |
| Drift archive | `drift-archive-{timestamp}.json` | `drift-archive-2026-03-24T08-00-00Z.json` |
| Monitoring results archive | `monitoring-results-archive-{timestamp}.json` | |
| Drift log (monthly) | `drift-log-{YYYY-MM}.json` | `drift-log-2026-03.json` |
| Health report | `monitor-health-{YYYY-WW}.md` | `monitor-health-2026-W13.md` |
| Snapshot | `snapshot-{env}.json` in `snapshots/{YYYY-MM-DD}/` | |
