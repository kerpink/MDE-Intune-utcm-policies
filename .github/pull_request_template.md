## Intune UTCM Policy Change Request

> Complete all fields. PRs with incomplete fields will not be approved.

---

### 1. Change Type
<!-- Select one -->
- [ ] New Policy
- [ ] Modify Existing Policy
- [ ] Remove Policy
- [ ] Drift Remediation (baseline update to match authorized change)

---

### 2. Business Justification
<!-- Why is this change required? Reference ticket/project if applicable -->


---

### 3. Security Risk Rating
<!-- Select one. High rating requires Security Architect approval (enforced via CODEOWNERS) -->
- [ ] Low — no user impact, no security posture change
- [ ] Medium — limited user impact or minor posture adjustment
- [ ] High — broad user impact or significant security posture change

---

### 4. Environment Targeted
<!-- Select all that apply -->
- [ ] Development (`baselines/dev/`)
- [ ] Test (`baselines/test/`)
- [ ] Production (`baselines/prod/`)

---

### 5. Test Evidence
<!-- Required for Test and Production PRs. Paste a link to a screenshot or export showing the dev/test monitor ran successfully after this baseline was applied. -->
> **For Production PRs:** Attach screenshot of `UTCM-TEST-EndpointSecurity` monitor showing `runStatus: successful` with 0 active drifts after a minimum 7-day soak.

_Test evidence:_

---

### 6. Rollback Plan
<!-- How will this be rolled back if the monitor reports unexpected drifts? -->


---

### 7. Associated Drift Issue
<!-- If this PR is remediating an active drift, link the GitHub Issue here -->
Closes #

---

### Checklist
- [ ] Baseline JSON files validated against `schemas/baseline-schema.json` (automated by `validate-baseline` check)
- [ ] `resourceType` values verified against the approved policy whitelist
- [ ] No secrets or tenant-specific credentials included in JSON files
- [ ] Monitor registry not modified (monitorIds should not change unless creating a new monitor)
- [ ] CAB ticket attached (Production PRs only)
