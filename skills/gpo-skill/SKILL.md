---
name: gpo-skill
description: "Production-safe Group Policy guidance for OU/GPO design, AD delegation and Tier 0 security, processing/filtering/loopback, troubleshooting, GPMC/AGPM/Central Store, modern user state, AD/PingCastle security hardening, and Hybrid/Intune coexistence. Use when designing, implementing, hardening, migrating, or troubleshooting Group Policy."
---

# Group Policy Best Practices Skill

Use this skill to answer Group Policy questions with practical, production-safe guidance grounded in the local reference set and Microsoft-validated behavior.

## Operating approach

1. Clarify the user's environment and apply the **join-state & connectivity gate** first:
   - **Entra-joined devices:** GPOs do not apply; route to Intune Settings Catalog / CSPs (`references/modernization.md`).
   - **Hybrid Entra-joined or remote laptops:** Evaluate DC line-of-sight limits (startup, synchronous logon, and 90-minute refreshes fail off-network) and Intune coexistence (`references/modernization.md`).
   - **AD-joined workstations/servers:** Confirm domain scope, OS versions, target users/computers, and whether the task is design, implementation, hardening, or troubleshooting.
2. Use this file as the table of contents and load only the one or two reference files that match the task.
3. Prefer domain-level reference files over many tiny files so context stays focused and discoverable.
4. Prefer the least-risk option that preserves clarity, performance, and rollback.
5. When troubleshooting, validate scope, precedence, replication, and client-side extension behavior before recommending design changes.

## Core principles

- Design OUs and GPOs together, aligned with AD Tiering / Enterprise Access Model boundaries.
- Prefer clear naming, shallow OU structures, and consistent conventions.
- Link mainly to OUs; use domain links only for genuine domain-wide standards and site links only when topology truly requires them.
- Prefer security groups, pilot OUs, or loopback-aware design over layered exceptions.
- Avoid routine `Enforced` and avoid editing the Default Domain Policy or Default Domain Controllers Policy except where genuinely necessary.
- Keep GPOs comprehensible: control high-cost extensions, disable unused user or computer halves, and separate baselines from exceptions.
- Use pilots, backups, and AGPM or modern change control before production rollout.

## Non-negotiable heuristics

- Assume Local → Site → Domain → OU processing order (with Link Order 1 winning conflicts at the same container) unless evidence proves otherwise.
- Treat security filtering and WMI filters as targeting tools, not substitutes for poor OU design.
- **MS16-072 rule:** When removing `Authenticated Users` from Security Filtering on a user-scoped GPO, grant `Read` (without `Apply Group Policy`) to `Authenticated Users` or `Domain Computers` on the Delegation tab so the computer account can fetch the GPO.
- Treat GPO write/link permissions as a **Tier 0 / privilege escalation surface** (`Edit Settings`, `WriteDacl`, `WriteOwner` grant effective `SYSTEM` control over computers in scope).
- Use loopback only for shared-device or tightly controlled scenarios, and state whether merge or replace is intended.
- Prefer modern software deployment platforms such as Intune or another current deployment system over legacy Group Policy Software Installation except for narrow legacy cases.
- Group Policy Preferences `cpassword` is not recommended and must be treated as a security finding to remove; recommend **modern Windows LAPS** (not legacy Microsoft LAPS) for local admin password management.
- AGPM v4 SP3 extended support **ended on April 14, 2026**; keep operational guidance for existing estates where it works well, while making its past-EOL status and modern alternatives explicit for new investments.
- Treat Folder Redirection, roaming profiles, software deployment, printer preferences, and Central Store changes as high-impact work that needs phased rollout or rollback planning.
- Confirm both Active Directory and SYSVOL (DFSR) replication when results look inconsistent.

## Reference loading

- `references/design.md` — OU structure, GPO design, AD Tiering/delegation, baseline-versus-exception patterns, default policy guidance, PSOs, and rollout order.
- `references/processing.md` — precedence, Link Order 1, `Enforced`, MS16-072 security filtering, WMI vs. ILT, loopback, Fast Logon Optimization, DFSR replication, and actionable troubleshooting.
- `references/user-state.md` — Folder Redirection, roaming profiles, primary computers, modern replacements (OneDrive KFM, ESR, Windows Backup for Organizations, FSLogix), preferences/scripts, modern Windows LAPS, and software deployment.
- `references/gpmc.md` — GPMC operations, Central Store lifecycle, Windows 11/PAW editing hygiene, ADMX upgrade pitfalls, and rollback.
- `references/agpm.md` — AGPM past-EOL lifecycle, operational workflow for existing estates, roles, rollback, and modern alternatives.
- `references/operations.md` — WSUS + modern patching alternatives, VDI/shared devices, and slow-policy investigations.
- `references/hardening.md` — Two-layer hardening model: Microsoft Security Baselines (SCT) vs. targeted AD/PingCastle/Locksmith overlays (NTLM, SMB/LDAP signing, Kerberos AES/FAST, LLMNR/mDNS, IPv6 RA, DC Spooler, PowerShell Transcription, USB auditing, WDAC/AppLocker/SRP, Windows LAPS, BitLocker, WHfB, ASR/Credential Guard).
- `references/modernization.md` — Join-state/remote-work decision gate, Hybrid Entra coexistence (`MDMWinsOverGP`), dual-management drift, and Intune Group Policy Analytics migration.
- `scripts/Disable-IPv6RouterDiscovery.ps1` — Audit-capable, RMM-grade PowerShell script to disable IPv6 Router Discovery on IPv4-only networks via GPO Startup Script or Scheduled Task.

## Delivery standard

Every implementation answer should state:

- where the GPO should be linked
- whether security filtering (including MS16-072 `Read` permissions) or loopback is needed
- how to validate the result
- how to back out the change safely
