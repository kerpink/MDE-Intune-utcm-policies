# Monitor Capacity Planning Document

**Document ID:** DOC-003
**Owner:** Security Architect
**Last Updated:** 2026-03-24
**Review Frequency:** Quarterly

---

## UTCM API Limits

| Limit | Value | Reference |
|---|---|---|
| Maximum monitors per tenant | 30 | UTCM API overview |
| Configuration resources checked per day (all monitors) | 800 | UTCM API overview |
| Snapshot resources per month | 20,000 | UTCM API overview |
| Concurrent active snapshot jobs | 12 | UTCM API overview |
| Snapshot retention | 7 days | UTCM API overview |
| Fixed drift retention | 30 days after resolution | UTCM API overview |
| Monitor run frequency | 6 hours (fixed: 6 AM, 12 PM, 6 PM, 12 AM UTC) | UTCM API overview |

---

## Current Capacity Usage

### Monitors

| Monitor Name | Environment | Policy Count | Status |
|---|---|---|---|
| UTCM-PROD-EndpointSecurity | prod | 6 | Active |
| **Total used** | | | **1 / 30 (3%)** |

### Daily Configuration Resource Budget

| Monitor | Resources/Run | Runs/Day | Daily Total |
|---|---|---|---|
| UTCM-PROD-EndpointSecurity | 6 | 4 | 24 |
| **Total** | | | **24 / 800 (3%)** |

### Snapshot Budget

| Usage | Value |
|---|---|
| Snapshots per month (current) | 1 (production) |
| Resources per snapshot | ~6 |
| Monthly snapshot resources | ~6 / 20,000 (<1%) |

---

## Capacity Headroom

Current utilization is very low. The following expansion scenarios are feasible within existing limits:

| Scenario | Additional Monitors | Additional Resources/Day | New Daily Total |
|---|---|---|---|
| Add 10 more policy types to prod monitor | 0 | 40 | 64 (8%) |
| Add Exchange Online monitor | 1 | 12 | 36 (5%) |
| Add Entra ID monitor | 1 | varies | TBD |
| Full workload expansion (all 6 services) | ~5 | varies | Review at time |

---

## Growth Alerts

The `monitor-health-report.yml` workflow reports weekly on:
- Monitor count vs. 30-monitor limit
- Daily resource usage vs. 800/day limit
- SP credential expiry (alert at 14 days remaining)

**Action threshold:** If daily resource usage exceeds 600/day (75%), review and optimize monitor configurations before adding new workloads.

---

## Quarterly Review Checklist

- [ ] Review active monitor count vs. 30-monitor limit
- [ ] Review daily resource usage trend from weekly health reports
- [ ] Confirm SP client secret rotated within 90-day window
- [ ] Verify all monthly snapshot archives committed to `snapshots/`
- [ ] Confirm fixed drift exports running before 30-day deletion window
- [ ] Assess need for additional policy types or workloads
