# ADR-001: Adoption of Microsoft UTCM for Intune Endpoint Security Policy Management

**Status:** Accepted
**Date:** 2026-03-24
**Deciders:** Security Architect, Endpoint Security Engineering Team
**Document ID:** DOC-001

---

## Context

Intune Endpoint Security policies were previously managed manually through the Intune Admin Center. This approach produced no audit trail, allowed unreviewed changes, and had no mechanism to detect or alert on configuration drift. The organization required a solution that would:

1. Track all policy changes through version control
2. Enforce a formal approval process before changes take effect
3. Detect unauthorized or accidental configuration drift
4. Generate audit documentation automatically
5. Be supportable and maintained by Microsoft

## Decision

Adopt **Microsoft Unified Tenant Configuration Management (UTCM)** via the Microsoft Graph beta API as the configuration-as-code backbone for Intune Endpoint Security policy management.

UTCM will be operated in **monitor-only mode** (`mode: monitorOnly`). Automated remediation via the Intune Graph API is deferred as a future feature update (Option 2).

Policy desired state will be defined in JSON baseline files, version-controlled in this GitHub repository, with all changes flowing through a peer-reviewed pull request process.

## Alternatives Considered

| Option | Description | Reason Rejected |
|---|---|---|
| **Microsoft365DSC** | PowerShell-based Desired State Configuration | Community-maintained, PowerShell complexity, not natively supported by Microsoft |
| **CoreView Configuration Manager** | Third-party SaaS | Licensing cost, external dependency, less GitHub Actions integration |
| **Manual admin center + change tickets** | Status quo | No automation, no drift detection, human error prone |
| **UTCM with auto-remediation (Option 2)** | Graph API PATCH to fix drift automatically | Deferred — requires additional `DeviceManagementConfiguration.ReadWrite.All` permission and careful testing |

## Consequences

### Positive
- Native Microsoft support — UTCM is a first-party Graph API solution
- Git history provides a permanent, immutable audit trail of all baseline changes
- UTCM monitors run every 6 hours automatically — no polling infrastructure needed
- JSON baseline files are human-readable and diff-friendly in pull requests
- GitHub Actions provide the approval gate, notification, and automation layer

### Negative / Risks
- UTCM is currently in **preview** — API may have breaking changes
- Updating a monitor baseline **wipes all prior drifts and monitoring results** from the UTCM API (mitigated: `apply-baseline.yml` archives before PATCH)
- Snapshots are retained for only **7 days** in UTCM (mitigated: `snapshot-capture.yml` downloads immediately)
- Fixed drifts are deleted after **30 days** (mitigated: monthly export by `drift-detection.yml`)
- Monitor-only mode means drift remediation is still manual (accepted — Option 2 planned)
- No staging environment — mitigated by dry-run workflow (`dry-run.yml`) which provides a property-level diff preview before any PATCH is issued

## Capacity Constraints

| Limit | Value | Current Usage |
|---|---|---|
| Monitors per tenant | 30 | 1 (3%) |
| Configuration resources checked per day | 800 | 24 (3%) |
| Snapshot resources per month | 20,000 | ~6 |
| Active snapshot jobs | 12 | Managed by workflow |

## Related Documents

- [docs/setup/auth-service-principal-guide.md](../setup/auth-service-principal-guide.md) — DOC-002
- [docs/setup/monitor-capacity-plan.md](../setup/monitor-capacity-plan.md) — DOC-003
- [docs/setup/repo-structure-guide.md](../setup/repo-structure-guide.md) — DOC-004
