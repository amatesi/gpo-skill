# GPMC and Central Store

## Contents

- [GPMC operating practices](#gpmc-operating-practices)
- [Central Store lifecycle](#central-store-lifecycle)
- [ADMX, PAW, and editing hygiene](#admx-paw-and-editing-hygiene)
- [Backup and rollback](#backup-and-rollback)

## GPMC operating practices

- Use GPMC as the primary console for linking, ordering, backup, restore, results, and modeling.
- Use Group Policy Results and Group Policy Modeling before editing live design based on guesswork.
- Remember that Group Policy Modeling is a simulation of domain policy and does not include local GPOs, so compare it with actual Results when validating production behavior.
- Back up important GPOs before meaningful changes.
- Keep link order, disabled links, and inheritance settings readable.

## Central Store lifecycle

- Maintain a single production Central Store in SYSVOL (`\\<domain>\SYSVOL\<domain>\Policies\PolicyDefinitions`).
- Build staged versioned `PolicyDefinitions` folders before replacing the live set.
- Merge required operating system and application ADMX and ADML files into the staged folder.
- Keep language folders (`en-US`, etc.) aligned with the ADMX set you publish.
- Use a rename or swap process so rollback is easy if the new templates cause issues.
- Copy updated ADMX and ADML files into SYSVOL deliberately; the Central Store does not update itself from admin workstations.

## ADMX, PAW, and editing hygiene

- Perform Group Policy administration from hardened **Windows 11 or supported Windows Server Privileged Access Workstations (PAWs)** / Tier 0 jump hosts — not general-purpose or EOL Windows 10 workstations.
- Avoid template drift between the editing workstation and the Central Store.
- **ADMX upgrade pitfalls:**
  - Watch for namespace or duplicate-resource errors (e.g., `WindowsStore`, `TerminalServer`, `INETRES`, `SearchOCR`) when mixing ADMX files across OS generations in `PolicyDefinitions`.
  - Validate that deprecated-setting warnings on OS upgrades do not silently drop or break existing registry values.
  - Maintain a deliberate update cadence for **third-party and Microsoft app ADMX templates** (Microsoft Edge, Chrome, Microsoft 365 Apps, OneDrive, FSLogix, Windows LAPS).
- Validate template changes in a test GPO or pilot before broad editing sessions.

## Backup and rollback

- Know whether rollback will be by unlinking, disabling the link, restoring a GPO backup, or reverting the Central Store template set.
- Keep rollback steps documented before a wide policy or template update.
