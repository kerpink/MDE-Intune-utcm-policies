# Intune Endpoint Security — UTCM Policy Management

[![validate-baseline](https://github.com/[REPLACE-ORG]/intune-utcm-policies/actions/workflows/validate-baseline.yml/badge.svg)](https://github.com/[REPLACE-ORG]/intune-utcm-policies/actions/workflows/validate-baseline.yml)
[![drift-detection](https://github.com/[REPLACE-ORG]/intune-utcm-policies/actions/workflows/drift-detection.yml/badge.svg)](https://github.com/[REPLACE-ORG]/intune-utcm-policies/actions/workflows/drift-detection.yml)
[![monitor-health](https://github.com/[REPLACE-ORG]/intune-utcm-policies/actions/workflows/monitor-health-report.yml/badge.svg)](https://github.com/[REPLACE-ORG]/intune-utcm-policies/actions/workflows/monitor-health-report.yml)

Configuration-as-code management of Intune Endpoint Security Policies using **Microsoft Unified Tenant Configuration Management (UTCM)** via the Microsoft Graph API.

---

## Overview

This repository is the single source of truth for the desired state of Intune Endpoint Security Policies. All changes are tracked, version-controlled, peer-reviewed, and automatically applied to UTCM monitors via GitHub Actions.

**Key capabilities:**
- Policy changes require PR approval before taking effect
- UTCM monitors detect configuration drift every 6 hours
- Drift events automatically open GitHub Issues and post to Microsoft Teams
- All merges produce immutable audit log entries
- Policy documentation is auto-generated on every production merge

**Remediation scope:** Monitor-only (`mode: monitorOnly`). Automated remediation via Intune Graph API is planned as a future feature update.

---

## Environment

| Environment | Monitor Name | Branch | Approvals Required |
|---|---|---|---|
| Production | `UTCM-PROD-EndpointSecurity` | `main` | 2 (Security Architect required) |

---

## In-Scope Endpoint Security Policies

| Policy | Resource Type | Baseline File |
|---|---|---|
| Antivirus (Windows 10) | `antivirusPolicyWindows10SettingCatalog` | `antivirus-windows10.json` |
| ASR Rules (ConfigMgr) | `attackSurfaceReductionRulesPolicyWindows10ConfigManager` | `asr-rules-configmgr.json` |
| ASR Rules (Setting Catalog) | `settingCatalogAsrRulesPolicyWindows10` | `asr-rules-catalog.json` |
| Defender for Endpoint Onboarding | `deviceConfigurationDefenderForEndpointOnboardingPolicyWindows10` | `defender-onboarding-win10.json` |
| Endpoint Protection | `deviceConfigurationEndpointProtectionPolicyWindows10` | `endpoint-protection-win10.json` |
| Endpoint Detection & Response | `endpointDetectionAndResponsePolicyWindows10` | `edr-win10.json` |

---

## Quick Start

### Prerequisites
- Member of `@endpoint-security-team` GitHub team
- Access to Microsoft Teams drift alert channel
- Review [docs/setup/auth-service-principal-guide.md](docs/setup/auth-service-principal-guide.md) before making your first change

### Previewing Changes Before Merging (Dry Run)

Before opening a PR, run the dry-run workflow to preview exactly what will be applied to the production UTCM monitor:

1. Go to **Actions > Dry Run — Preview Baseline Changes > Run workflow**
2. Review the property-level diff in the workflow summary
3. Review the Teams notification (orange "DRY RUN" card) posted to the drift alert channel
4. No PATCH is issued — the monitor is never modified

### Making a Policy Change

1. **Create a feature branch** from `main`:
   ```bash
   git checkout main && git pull
   git checkout -b feature/update-antivirus-exclusions
   ```

2. **Edit the relevant baseline JSON** under `baselines/prod/endpoint-security/`

3. **Optionally run a dry run** via `workflow_dispatch` to preview the property diff

4. **Open a PR** to `main` — the PR template will guide you through required fields

5. **Wait for `validate-baseline` check** to pass — it posts a property diff table as a PR comment

6. **Get 2 approvals** (Security Architect mandatory via CODEOWNERS)

7. **Merge** — `apply-baseline.yml` automatically archives drift history and PATCHes the prod monitor

8. **Monitor the next 6-hour drift cycle** — confirmed by absence of new drift GitHub Issues

See [docs/setup/repo-structure-guide.md](docs/setup/repo-structure-guide.md) for the full change flow.

---

## Repository Structure

```
intune-utcm-policies/
├── .github/
│   ├── workflows/            # 8 GitHub Actions workflows
│   ├── CODEOWNERS            # Enforced reviewer requirements
│   └── pull_request_template.md
├── baselines/
│   └── prod/endpoint-security/   # 6 baseline JSON files
├── monitors/
│   └── prod/monitor-registry.json
├── schemas/
│   └── baseline-schema.json      # JSON Schema Draft-07
├── scripts/                      # PowerShell helper scripts
├── docs/
│   ├── architecture/             # ADR-001
│   ├── setup/                    # Auth guide, capacity plan, repo guide
│   ├── runbooks/                 # Initial capture, drift triage
│   ├── audit/                    # change-log.md (auto-generated)
│   ├── policy-catalog/           # Auto-generated on prod merge
│   └── reports/                  # Weekly health reports (auto-generated)
└── snapshots/                    # Monthly UTCM snapshots (auto-captured)
```

---

## GitHub Secrets Required

| Secret | Description |
|---|---|
| `AZURE_TENANT_ID` | M365 tenant GUID |
| `AZURE_CLIENT_ID` | Pipeline Service Principal application ID |
| `AZURE_CLIENT_SECRET` | Pipeline Service Principal client secret (rotate every 90 days) |
| `TEAMS_WEBHOOK_URL` | Incoming webhook URL for drift alert + health report Teams channel |

---

## Documentation

| Document | Location |
|---|---|
| Architecture Decision Record | [docs/architecture/ADR-001-utcm-adoption.md](docs/architecture/ADR-001-utcm-adoption.md) |
| Auth & SP Setup Guide | [docs/setup/auth-service-principal-guide.md](docs/setup/auth-service-principal-guide.md) |
| Monitor Capacity Plan | [docs/setup/monitor-capacity-plan.md](docs/setup/monitor-capacity-plan.md) |
| Repo Structure & Branching | [docs/setup/repo-structure-guide.md](docs/setup/repo-structure-guide.md) |
| Initial Baseline Capture Runbook | [docs/runbooks/initial-baseline-capture.md](docs/runbooks/initial-baseline-capture.md) |
| Drift Triage Runbook | [docs/runbooks/drift-triage.md](docs/runbooks/drift-triage.md) |
| Change Control Log | [docs/audit/change-log.md](docs/audit/change-log.md) |

---

## Support

- **Drift alerts:** Check [GitHub Issues](../../issues?q=label%3Adrift-incident) filtered by `drift-incident`
- **Health reports:** See [docs/reports/](docs/reports/)
- **Questions:** Contact `@endpoint-security-team`
