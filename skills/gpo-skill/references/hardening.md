# Security Hardening

## Contents

- [Two-layer hardening model](#two-layer-hardening-model)
- [Layer 1: Microsoft Security Baselines (SCT)](#layer-1-microsoft-security-baselines-sct)
- [Layer 2: Protocol and authentication overlays](#layer-2-protocol-and-authentication-overlays)
- [Layer 2: Auditing and visibility overlays](#layer-2-auditing-and-visibility-overlays)
- [Layer 2: Name resolution and IPv6 hardening](#layer-2-name-resolution-and-ipv6-hardening)
- [Layer 2: Application control, DC, and endpoint overlays](#layer-2-application-control-dc-and-endpoint-overlays)

## Two-layer hardening model

- **Do not hand-build duplicate GPOs for settings already covered by Microsoft Security Baselines.**
- **Layer 1 (Foundation):** Import **Microsoft Security Baselines** via the Security Compliance Toolkit (SCT) and track deltas with Policy Analyzer. Keep dedicated baselines for Domain Controllers, Member Servers, and Workstations. (On Windows Server 2025, native `OSConfig` can also enforce and monitor baseline drift alongside GPOs.)
- **Layer 2 (Targeted Overlays):** Layer smaller, dedicated hardening GPOs only for high-value AD/PingCastle/Locksmith controls and environment-specific settings not covered by SCT.
- **Audit-first rule:** Every protocol restriction, application control policy, and ASR rule must be piloted in audit mode before enforcement.

## Layer 1: Microsoft Security Baselines (SCT)

Modern SCT baselines already cover these controls — verify them in Policy Analyzer instead of recreating them:

- **NTLMv2 enforcement:** `LmCompatibilityLevel = 5` (Send NTLMv2 response only; refuse LM & NTLM).
- **LLMNR disabled:** `Turn off multicast name resolution = Enabled`.
- **SMB signing:** `Microsoft network server: Digitally sign communications (always) = Enabled` (plus `if client agrees` and client-side signing).
- **LDAP server signing (DC baseline):** `Domain controller: LDAP server signing requirements = Require signing`.
- **Kerberos AES only:** `Network security: Configure encryption types allowed for Kerberos` (AES128 + AES256 + Future; no DES/RC4).
- **Kerberos auditing (DC baseline):** `Audit Kerberos Authentication Service` and `Audit Kerberos Service Ticket Operations` (Success, Failure).
- **USB / Removable Storage file-access auditing:** `Advanced Audit Policy → Object Access → Audit Removable Storage` (Success, Failure → Security Event ID `4663`), with `Audit: Force audit policy subcategory settings = Enabled`.
- **Credential Guard & LSA Protection (`RunAsPPL`):** Included in modern Windows 11 / Server 2022+ baselines (validate VBS hardware compatibility in pilot).

## Layer 2: Protocol and authentication overlays

High-signal PingCastle and NTLM-relay hardening controls beyond default SCT baselines:

- **NTLM auditing:** Enable `Network security: Restrict NTLM: Audit...` policies to identify legacy NTLM dependencies before tightening NTLM restrictions.
- **LDAP Channel Binding (DCs):** Set `LdapEnforceChannelBinding = 2` (Always) after auditing Event ID `3039` for unsigned/unbound LDAPS clients.
- **Kerberos `DefaultDomainSupportedEncTypes` (DCs):** Set `HKLM\SYSTEM\CurrentControlSet\Services\KDC\DefaultDomainSupportedEncTypes` to `0x18` (AES128 + AES256) or `0x38` (adds `0x20` AES session keys). **Audit Event ID `4769` for RC4 tickets first** or legacy service accounts will break.
- **Kerberos Armoring (FAST) & PKInit Freshness:**
  - KDC: `KDC support for claims, compound authentication and Kerberos armoring = Supported`.
  - Clients: `Claims, compound authentication for Dynamic Access Control and Kerberos armoring options = Supported` and `PKInit Freshness Extension = Supported`.
  - Validate in pilot before considering `Required`.
- **Locksmith / AD CS boundary note:** Locksmith primarily audits AD CS templates, CA flags, and IIS EPA (configured on AD CS, not GPO). GPOs reinforce Locksmith findings indirectly via NTLM relay mitigation (SMB/LDAP signing, NTLMv2, disabling LLMNR/mDNS) and certificate autoenrollment hygiene.

## Layer 2: Auditing and visibility overlays

- **PowerShell Transcription (`Turn on PowerShell Transcription`):**
  - Not enabled by default in SCT baselines because it requires organization-specific storage and governance.
  - Enable alongside **PowerShell Script Block Logging** (Event ID `4104`) and `Include invocation headers`.
  - **Mandatory safeguards:** Point `OutputDirectory` to a locked-down folder with strict write-only/restricted NTFS ACLs (transcripts capture plaintext console output, including potential secrets/PII) and implement automated log retention/cleanup so flat text files do not fill disks.
- **USB device-connect auditing (supplement):**
  - SCT's `Audit Removable Storage` logs file/volume access (`4663`), not hardware plug-in events.
  - If device plug-in/hardware-ID tracking is required, also enable `Advanced Audit Policy → Detailed Tracking → Audit Plug and Play Events` (Success → Event ID `6416`).

## Layer 2: Name resolution and IPv6 hardening

- **Disable mDNS:** Set `HKLM\SYSTEM\CurrentControlSet\Services\Dnscache\Parameters\EnableMDNS = 0` (`REG_DWORD`).
- **Mitigate mitm6 / rogue DHCPv6 / WPAD:** Disable WPAD if unused and enforce DHCPv6 Guard / RA Guard on network switches.
- **IPv6 Router Discovery (RA) hardening on IPv4-only networks:**
  - No native ADMX setting exists for per-interface IPv6 Router Discovery.
  - Use `scripts/Disable-IPv6RouterDiscovery.ps1` via a GPO Computer Startup Script or Scheduled Task on **IPv4-only networks** (never apply blindly to dual-stack or IPv6-dependent networks).
  - Pilot with `-AuditOnly` first; use `-IncludeVirtualMachines` only when explicitly intended; inspect `C:\ProgramData\IPv6Hardening\` logs and exit codes (`0` success, `1` fatal, `2` adapter errors).
  - Roll back using `Set-NetIPInterface -InterfaceIndex <IfIndex> -AddressFamily IPv6 -RouterDiscovery Enabled` (or `ControlledByDHCP`) per the logged `ROLLBACK-REFERENCE` lines.

## Layer 2: Application control, DC, and endpoint overlays

- **Application Control:** Prefer **App Control for Business (WDAC)**, **AppLocker**, or **SRP** based on environment requirements.
  - For AppLocker: roll out in audit mode first, set `Application Identity` service to Automatic, verify Windows edition requirements, and explicitly block user-writable paths (such as `C:\Windows\Tasks` and `C:\Windows\Temp`) because default AppLocker rules alone are not a complete security boundary.
- **Disable Print Spooler on Domain Controllers:** Set the `Spooler` service to `Disabled` on DCs to mitigate PrintNightmare and coercion attacks (PingCastle finding).
- **Modern Windows LAPS & `cpassword` removal:** Audit SYSVOL for legacy GPP `cpassword` XMLs using **GPOZaurr** (`Invoke-GPOZaurr`) or **PingCastle** and remove them; deploy **modern Windows LAPS** (native in Windows 11 / Server 2019+, with encrypted AD DS or Entra ID escrow — not legacy Microsoft LAPS).
- **BitLocker recovery escrow:** Use the modern per-drive policies (`Operating System Drives`, `Fixed Data Drives`, `Removable Data Drives`) to back up recovery keys to **AD DS** (AD-joined) and/or **Entra ID** (Hybrid Entra-joined), and require backup to succeed before enabling BitLocker. (Note: MBAM is EOL.)
- **Windows Hello for Business (WHfB):** Enable `Use Windows Hello for Business` and `Use cloud trust for on-premises authentication` (Cloud Kerberos Trust) for modern passwordless on-prem auth; enable `Use PIN Recovery` optionally where Entra ID PIN recovery is configured.
- **Attack Surface Reduction (ASR) rules:** Configure via GPO/Intune in audit mode first, review exclusions, then enforce.
