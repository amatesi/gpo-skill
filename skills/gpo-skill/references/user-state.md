# User State

## Contents

- [Folder Redirection](#folder-redirection)
- [Roaming profiles](#roaming-profiles)
- [Primary computers](#primary-computers)
- [Modern user-state alternatives](#modern-user-state-alternatives)
- [Preferences, scripts, and Windows LAPS](#preferences-scripts-and-windows-laps)
- [Software deployment](#software-deployment)
- [Desktop, browser, and shell controls](#desktop-browser-and-shell-controls)

## Folder Redirection

- **Status:** Still supported, but **not recommended** for modern endpoints due to Offline Files (CSC) sync fragility, VPN-less remote-work breakage, and first-time move overhead. Prefer **OneDrive Known Folder Move (KFM)** for modern workstations.
- For existing estates that still rely on Folder Redirection:
  - Configure it in the dedicated user-side Folder Redirection node, not via ad-hoc scripts.
  - Redirect only the folders that benefit from central management and use unique per-user target paths (root path creating a separate folder per user).
  - Validate share and NTFS permissions before rollout; decide in advance whether support staff need access or whether Microsoft's default of exclusive user rights is acceptable.
  - Define policy removal behavior before production rollout and roll out gradually because first-time folder moves are expensive.

## Roaming profiles

- **Status:** Still supported, but **not recommended** for modern workstations or VDI due to profile bloat, modern app/cache incompatibility (Teams, Outlook OSTs, MSIX/UWP apps), and slow sign-ins. Prefer **Enterprise State Roaming (ESR)** / **Windows Backup for Organizations** for physical endpoints and **FSLogix Profile Containers** for VDI/AVD/RDS.
- For existing estates that still rely on Roaming User Profiles:
  - Deploy Folder Redirection before Roaming User Profiles so the profile stays smaller and sign-in remains faster.
  - Treat AppData, caches, and browser data carefully because they inflate profile size and logon time.
  - Use separate profile versions across different Windows profile versions rather than expecting in-place migration.
  - If the profile share uses DFS Namespaces/Replication, ensure users reach only one authoritative target to avoid conflicting edits; if clustered, disable continuous availability on the share to avoid performance issues.
  - Separate profile reset/recovery procedures from normal policy design and avoid combining multiple user-state technologies without clear folder ownership.

## Primary computers

- Designate primary computers before enabling Folder Redirection or Roaming User Profile GPOs when you want data to stay off non-primary devices.
- If you enable primary computer support for Roaming User Profiles, enable it for Folder Redirection as well so user files stay out of the roaming profile.
- Test both the primary and non-primary experience so support teams know expected local versus roaming behavior.

## Modern user-state alternatives

- **OneDrive Known Folder Move (KFM):** Replaces Folder Redirection for Desktop, Documents, and Pictures; configurable via OneDrive ADMX templates on AD-joined/Hybrid devices or Intune Settings Catalog.
- **Enterprise State Roaming (ESR) & Windows Backup for Organizations:** Replaces Roaming User Profiles for OS settings and app preferences on Entra-joined / Hybrid Entra-joined workstations (paired with Edge/Chrome cloud profile sync).
- **FSLogix Profile Containers:** Standard replacement for Roaming User Profiles and Folder Redirection in pooled/non-persistent VDI, AVD, and RDS environments.

## Preferences, scripts, and Windows LAPS

- Group Policy Preferences process items from top to bottom.
- Be careful with item-level targeting (ILT), replace actions, and stop-on-error behavior. Avoid broad WMI queries inside ILT — they carry the same client evaluation latency risk as whole-GPO WMI filters (`references/processing.md`).
- **GPP `cpassword` is not recommended** and must be treated as a security finding to audit and remove wherever found in SYSVOL.
- Use **modern Windows LAPS** (native in Windows 11 and Windows Server 2019+, supporting encrypted AD DS backup or Entra ID escrow) for local administrator password management — **not** legacy Microsoft LAPS and never GPP passwords.
- Avoid replace-heavy printer mappings and other high-churn preference items unless truly necessary.
- Keep logon and startup scripts short, deterministic, and easy to disable for testing.
- Document support impact for auto-logon, power-plan, or printer preference changes.

## Software deployment

- Do not treat Group Policy Software Installation (GPSI) as the first-choice software deployment platform; it is legacy technology (`.msi`/`.zap` only, no detection/remediation/reporting, no internet delivery) and should lose to modern tools such as Intune, ConfigMgr, or current endpoint management platforms.
- Treat GPSI strictly as a fallback for narrow legacy cases.
- When GPSI must be used: use clean, stable UNC paths, keep package ownership and deployment timing clear, remember it processes at startup/logon (not background refresh, and subject to Fast Logon Optimization), separate packaging/targeting/rollout, and pilot before broad rollout.

## Desktop, browser, and shell controls

- Prefer supported Administrative Template settings over scripts or registry hacks.
- Keep wallpaper, browser home page, Control Panel visibility, and shell customization separate from security baselines.
- Treat user-experience policy as a managed service with validation and rollback, not as harmless decoration.
