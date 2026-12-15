# Processing

## Contents

- [Processing order and precedence](#processing-order-and-precedence)
- [Scope and targeting](#scope-and-targeting)
- [Security filtering](#security-filtering)
- [WMI filtering vs. Item-Level Targeting](#wmi-filtering-vs-item-level-targeting)
- [Loopback processing](#loopback-processing)
- [Refresh, Fast Logon Optimization, and replication](#refresh-fast-logon-optimization-and-replication)
- [Troubleshooting flow](#troubleshooting-flow)

## Processing order and precedence

- Default processing order is Local → Site → Domain → OU.
- In nested OUs, parent OUs apply before child OUs, so the closest OU wins if settings conflict.
- At the same container, **Link Order 1 has the highest precedence** (it is processed last, so it wins conflicts over Link Order 2, 3, etc.).
- `Enforced` overrides `Block Inheritance` and **inverts normal OU precedence**: an enforced GPO linked at a higher container (domain or parent OU) wins over child OUs. Use `Enforced` and `Block Inheritance` sparingly because they make troubleshooting harder.

## Scope and targeting

- Start by confirming whether the setting is user-side or computer-side.
- Confirm the object lives in the OU path you think it does.
- Link the GPO where the target object actually resides, not where it seems conceptually related.
- Disable the unused user or computer half of a GPO when only one side is needed, except when loopback requires User Configuration in a computer-scoped design.

## Security filtering

- Security filtering requires both `Read` and `Apply Group Policy`.
- **MS16-072 (KB3163622) requirement:** User-side GPOs are retrieved in the **computer account's** security context. If you remove `Authenticated Users` from Security Filtering to target a specific user security group, you **must** grant `Read` (without `Apply Group Policy`) to `Authenticated Users` or `Domain Computers` on the **Delegation** tab, or the GPO will silently fail to apply.
- Prefer positive inclusion groups over layered exclusions.
- Keep targeting readable so support teams can explain why a GPO applied or did not apply.

## WMI filtering vs. Item-Level Targeting

- Use WMI filters only when OU design and security filtering cannot express the target cleanly.
- Each GPO can have one WMI filter, while a single WMI filter can be reused by multiple GPOs.
- WMI filters are evaluated on the destination computer during policy processing; keep queries narrow and fast, and inspect them early when troubleshooting slow logon or startup.
- For Group Policy Preferences, prefer per-item **Item-Level Targeting (ILT)** (security group, OS, OU, IP range, registry) over whole-GPO WMI filters when only individual items need conditional targeting.
- **Warning:** WMI queries used *inside* GPP Item-Level Targeting carry the same client evaluation latency penalty as whole-GPO WMI filters — avoid broad or unindexed WMI queries in ILT.

## Loopback processing

- Use loopback **merge** when users need their normal user policy plus computer-specific overrides.
- Use loopback **replace** for tightly controlled shared devices such as kiosks, labs, training rooms, and session hosts.
- Do not disable the user half of a GPO that is meant to deliver loopback-driven user settings from the computer side.
- Document the reason for loopback clearly because it changes how user policy is expected to behave.

## Refresh, Fast Logon Optimization, and replication

- Computer policy applies at startup and user policy applies at logon.
- Background refresh normally occurs every 90 minutes with a random offset of up to 30 minutes on clients, and every 5 minutes on domain controllers. Do not shorten refresh intervals without a proven need.
- **Fast Logon Optimization (asynchronous processing):** Workstations process Group Policy asynchronously by default. Foreground-only CSEs (Folder Redirection, Software Installation, and some scripts/drive maps) therefore require **two logons or reboots** to take effect unless `"Always wait for the network at computer startup and logon"` is enabled.
- Confirm that the GPO replicated in **both** Active Directory and SYSVOL (DFSR) before assuming the client is wrong:
  - AD replication: `repadmin /replsummary`
  - SYSVOL (DFSR) replication: `dcdiag /test:dfsrevent` (note: FRS is unsupported on Windows Server 2019+).

## Troubleshooting flow

1. Confirm the object is in the expected OU.
2. Confirm the GPO link, Link Order (1 = highest), and whether the correct half of the GPO is enabled.
3. Check Security Filtering (including MS16-072 `Read` permissions for `Authenticated Users` / `Domain Computers` on user-scoped GPOs) and WMI filter / ILT results.
4. Check inheritance, `Enforced`, loopback behavior, and Fast Logon Optimization (whether a second logon/reboot is needed).
5. Confirm AD and SYSVOL (DFSR) replication, then validate on the client with actionable diagnostics:
   - `gpresult /h report.html` (run **elevated** to include Computer Configuration) or `gpresult /r /scope computer`
   - Event Log: `Microsoft-Windows-GroupPolicy/Operational` (Event IDs 4000–8000 series show exact CSE processing times for slow-logon analysis)
   - PowerShell `GroupPolicy` module: `Get-GPO`, `Get-GPOReport`, `Backup-GPO`, `Invoke-GPUpdate`, `Get-GPResultantSetOfPolicy`
   - **Do not rely on `rsop.msc`:** it is deprecated and does not display Group Policy Preferences.
   - **Domain-wide GPO health & MS16-072 audit:** Use **[GPOZaurr](https://github.com/EvotecIT/GPOZaurr)** (`Install-Module GPOZaurr` → `Invoke-GPOZaurr -Type All`) to audit unlinked/empty/orphaned GPOs, AD-vs-SYSVOL ACL consistency, MS16-072 permission anomalies, and `cpassword` findings.
   - **Temporary Kerberos diagnostics only:** If investigating Kerberos policy/auth failures, `HKLM\SYSTEM\CurrentControlSet\Control\Lsa\Kerberos\Parameters\LogLevel = 1` (`REG_DWORD`) enables verbose Kerberos logging to the System log — remove it after troubleshooting to avoid event log noise.
