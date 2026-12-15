# Operations

## Contents

- [WSUS policy patterns and modern alternatives](#wsus-policy-patterns-and-modern-alternatives)
- [VDI and shared-device patterns](#vdi-and-shared-device-patterns)
- [Security baselines and hardening](#security-baselines-and-hardening)
- [Slow policy and common issue investigation](#slow-policy-and-common-issue-investigation)
- [Problem patterns](#problem-patterns)

## WSUS policy patterns and modern alternatives

- Windows Update client policies live under the computer-side Windows Update administrative template path.
- Build device rings with security groups and at least a pilot-to-broad progression before broad rollout.
- Separate update source settings from targeting and restart behavior.
- Use pilot rings before production rollout.
- For WSUS client-side targeting, make sure the WSUS target group already exists and that the intranet update service location policy is enabled.
- Keep workstation and server restart policy distinct.
- Remember that Windows Server uses quality-update policy behavior; feature-update targeting guidance applies to Windows client devices, not normal Windows Server servicing.
- Align targeting with maintenance windows, support coverage, and user impact.
- Review deadlines and time-zone behavior before forcing restart outcomes.
- **Modern patching alternatives (alongside or replacing WSUS):**
  - **Windows Update for Business (WUfB) / Windows Autopatch:** Modern cloud-managed patching for Windows 11 endpoints (via Intune or GPO WUfB policies).
  - **Azure Update Manager:** Modern patching and maintenance-window orchestration for Windows Servers (on-premises via Azure Arc, or in Azure).

## VDI and shared-device patterns

- Separate pooled and personal VDI baselines.
- In non-persistent or pooled VDI, prefer **FSLogix Profile Containers** for profile roaming instead of relying on classic roaming profiles alone.
- Use loopback only where the shared-device scenario clearly requires it.
- Minimize profile bloat, background I/O, and recurring preference actions in non-persistent environments.
- Be cautious with Folder Redirection, roaming profiles, and heavy preferences in pooled or ephemeral sessions; modern app data (such as Teams VDI cache content) does not roam correctly with classic methods alone.

## Security baselines and hardening

- Start from **Microsoft Security Baselines (SCT)** and layer targeted AD/PingCastle/Locksmith hardening overlays on top without duplicating baseline settings.
- See `references/hardening.md` for the full two-layer hardening model (SCT baselines vs. custom overlays, PowerShell Transcription, USB auditing, protocol hardening, WDAC/AppLocker/SRP, modern Windows LAPS, BitLocker, WHfB, and IPv6 RA hardening).

## Slow policy and common issue investigation

- Start with scope and precedence, then inspect performance-heavy extensions.
- Check `Microsoft-Windows-GroupPolicy/Operational` (Event IDs 4000–8000 series) to measure exact per-CSE processing times.
- Common slow logon or startup suspects include WMI filters (and WMI queries inside GPP ILT), long scripts, printer preferences, software installation, synchronous processing, folder moves, and large WMI repositories.
- Consolidate fragmented GPOs when overlap is hurting performance or troubleshooting clarity.
- If only one side of a GPO is needed, disable the unused half.

## Problem patterns

- Policy not applying: check link location, MS16-072 security filtering, WMI filters/ILT, loopback, Fast Logon Optimization, and AD/DFSR replication.
- Policy applies but user experience is poor: inspect scripts, printers, folder moves, and profile size.
- Hardening causes app breakage: separate baseline from exceptions and pilot in audit mode before broad rollout.
- VDI instability: strip out recurring heavy actions and re-check user-state assumptions.
