# AGPM

## Contents

- [Support lifecycle note](#support-lifecycle-note)
- [When AGPM fits](#when-agpm-fits)
- [Roles and responsibilities](#roles-and-responsibilities)
- [Recommended workflow](#recommended-workflow)
- [Rollback, alternatives, and transition planning](#rollback-alternatives-and-transition-planning)

## Support lifecycle note

- AGPM v4 SP3 extended support **ended on April 14, 2026** (past EOL).
- AGPM remains a mature, effective change-control tool in environments that already run it and have an established operational model around it; keep its operational guidance intact for those estates.
- Make the April 14, 2026 end-of-support date explicit whenever AGPM is discussed, and weigh modern supported alternatives before committing new long-term investments to it.

## When AGPM fits

- Use AGPM where it is already deployed and approval workflows, offline editing, versioning, comparison, and archive-based rollback are relied upon operationally.
- For new long-term change-control investments, evaluate modern supported alternatives below rather than introducing a new dependency on an EOL product.

## Roles and responsibilities

- Use AGPM roles deliberately: Administrator, Approver, Editor, and Reviewer exist for a reason.
- Separate editing authority from deployment authority when change control matters.
- Restrict deployment to Approvers or equivalent approved roles.
- Treat check-in and check-out discipline as part of the control model, not optional process overhead.

## Recommended workflow

1. Create a new controlled GPO or bring an existing GPO under AGPM control.
2. Check out the GPO so editing is exclusive.
3. Edit the GPO offline.
4. Check in the GPO so others can review or deploy it.
5. Review the changes and approval path.
6. Deploy deliberately to production.

## Rollback, alternatives, and transition planning

- Use AGPM archive rollback when the GPO is AGPM-controlled and the archive is healthy.
- Keep a documented fallback path to ordinary GPMC backup and restore.
- Before any AGPM retirement or migration effort, document GPO ownership, approval boundaries, and rollback expectations.
- **Modern alternatives to AGPM:**
  - **Intune Settings Catalog + Multi-Admin Approval (MAA):** Primary replacement for migrated workstation policies.
  - **Git-backed GPO-as-Code / CI/CD:** Versioned GPMC backups combined with PowerShell `GroupPolicy` module automation, `BaselineManagement`, or Desired State Configuration (DSC).
  - **Supported third-party GP governance platforms:** Tools such as Quest GPOADmin, Semperis Directory Services Protector, or SDM Software for large on-premises AD estates requiring formal approval/rollback workflows.
