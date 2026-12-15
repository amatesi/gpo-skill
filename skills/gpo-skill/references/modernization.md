# Modernization and Intune Coexistence

## Contents

- [When not to use Group Policy](#when-not-to-use-group-policy)
- [Hybrid Entra coexistence and conflict resolution](#hybrid-entra-coexistence-and-conflict-resolution)
- [Migration workflow with Group Policy Analytics](#migration-workflow-with-group-policy-analytics)

## When not to use Group Policy

Apply this join-state and connectivity gate before designing any new GPO:

- **Microsoft Entra-joined devices:** Group Policy does not apply at all. Manage exclusively via **Intune Settings Catalog / CSPs**.
- **Remote or hybrid laptops (AD-joined or Hybrid Entra-joined):** GPOs require Domain Controller line-of-sight (corporate LAN or pre-logon VPN). Startup policies, synchronous logon policies, and reliable 90-minute background refreshes fail for off-network laptops; prefer Intune for endpoint configuration.
- **On-premises and Azure Arc-enabled Servers:** Group Policy remains a primary configuration mechanism alongside **Azure Machine Configuration / DSC** (and `OSConfig` on Windows Server 2025).

## Hybrid Entra coexistence and conflict resolution

- **Avoid dual-management drift:** Do not manage the same setting in both Group Policy and Intune simultaneously. Assign clear ownership per policy domain (for example, migrate browser, BitLocker, Windows Update, and OneDrive KFM to Intune while retiring the corresponding GPOs).
- **`MDMWinsOverGP` (`ControlPolicyConflict/MDMWinsOverGP`):**
  - Enabling `MDMWinsOverGP` tells Windows to prefer Intune MDM Policy CSP settings over conflicting ADMX-backed GPO settings during transition.
  - **Scope limitation:** `MDMWinsOverGP` applies to **Policy CSP** settings — it does **not** automatically override all GPO client-side extensions (such as Group Policy Preferences, scripts, or legacy Security Settings). Always unlink retired GPOs once migrated.

## Migration workflow with Group Policy Analytics

1. **Export:** Export individual GPO XML reports from GPMC or via native `Get-GPOReport -Guid <id> -ReportType Xml -Path <file>.xml` (note Intune's 4 MB per-XML file size limit).
2. **Analyze:** Import the GPO exports into **Intune Group Policy Analytics** to measure MDM/CSP coverage, identify deprecated settings, and flag ADMX-backed gaps.
3. **Rebuild cleanly:** Recreate only still-needed settings in **Intune Settings Catalog** — do not lift-and-shift legacy GPO bloat or obsolete workarounds.
4. **Pilot:** Target a Hybrid Entra-joined pilot group (with `MDMWinsOverGP` where needed) and verify effective policy without conflicts.
5. **Cut over & retire:** Unlink or security-filter out the legacy GPO for migrated devices so dual-management drift does not persist.
