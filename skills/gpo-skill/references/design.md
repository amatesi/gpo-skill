# Design

## Contents

- [Design goals](#design-goals)
- [OU design best practices](#ou-design-best-practices)
- [GPO design best practices](#gpo-design-best-practices)
- [Baseline, exception, and pilot pattern](#baseline-exception-and-pilot-pattern)
- [Delegation, AD Tiering, and scope hygiene](#delegation-ad-tiering-and-scope-hygiene)
- [Default policy guidance](#default-policy-guidance)
- [What to configure first](#what-to-configure-first)

## Design goals

- Design Active Directory structure and Group Policy together.
- Design OUs first for delegation and administration, then refine them for Group Policy scope and visibility control.
- Reflect administrative boundaries, delegation, and support ownership before convenience.
- Keep designs understandable for operations teams, not just elegant on paper.

## OU design best practices

- Keep OU names short, consistent, and purpose-driven.
- Prefer wider OU structures over deep nesting unless deeper structure is required for delegation or exception handling.
- Keep OU depth manageable; Microsoft recommends staying within about 10 levels for manageability.
- Separate privileged administrator objects and Tier 0 assets from standard user and workstation policy scope.
- Place users and computers into managed OUs instead of relying on the default `Users` and `Computers` containers, because GPOs cannot be applied there.
- Prefer homogeneous OUs that mostly contain either user objects or computer objects so the unused half of a GPO can often be disabled cleanly.
- Do not mirror the org chart unless it also reflects how systems are managed.
- Keep domain controllers in the built-in `Domain Controllers` OU unless you have a deliberate, tested reason to do otherwise.

## GPO design best practices

- Name GPOs so both target and purpose are obvious.
- Split GPOs when scope, lifecycle, or ownership differs.
- Do not create many tiny near-duplicate GPOs just to look modular.
- Keep baseline policy separate from exceptions, pilots, or temporary changes.
- Prefer OU links over site links unless network topology is the real requirement.
- Avoid routine use of `Enforced`; if it becomes common, the design probably needs cleanup.

## Baseline, exception, and pilot pattern

- Create broad baseline GPOs for common requirements.
- Layer smaller exception GPOs only where necessary.
- Use dedicated pilot OUs or security-filtered pilot groups before production rollout.
- Keep emergency rollback simple: unlink, disable the link, or restore the previous GPO state.

## Delegation, AD Tiering, and scope hygiene

- **Treat GPOs as a Tier 0 / privilege escalation surface:** Anyone with `Edit Settings`, `WriteDacl`, or `WriteOwner` on a GPO effectively has `SYSTEM` code execution on every computer (and control over every user) in its scope.
- Align GPO write, link, and OU permissions with **AD Tiering / Enterprise Access Model** — only Tier 0 administrators may modify or link GPOs affecting Domain Controllers, the domain root, or Tier 0 assets.
- Audit and tightly restrict `Group Policy Creator Owners` membership; by default, the creator becomes the Owner of every new GPO they create, which can introduce unintended lateral-movement paths.
- Delegate OU administration intentionally and minimally; do not delegate the domain container, default containers, or the `Domain Controllers` OU to non-Tier 0 administrators.
- Prefer group-based targeting over direct per-user exceptions.
- Heavy exclusion logic is usually a smell that the OU or GPO structure is fighting the requirement.
- If a single user or device needs special treatment, consider a test OU or targeted group before bending the link hierarchy.

## Default policy guidance

- **Default Domain Policy:** Reserve for settings that *must* be linked at the domain root to affect domain accounts — specifically **Password Policy, Account Lockout Policy, and Kerberos Policy**. Linking these settings to a child OU affects only *local* accounts on member machines, not domain accounts.
- Use **Fine-Grained Password Policies (PSOs)** when different password or lockout rules are needed for subsets of domain users (for example, privileged accounts versus standard users).
- **Default Domain Controllers Policy:** Reserve for DC-specific User Rights Assignment, Audit Policy, and core DC security boundaries. Do not turn either default policy into a catch-all baseline.
- Keep workstation, server, and user-experience settings in dedicated GPOs.
- Treat the domain root carefully because domain-linked settings have domain-wide impact and create Tier 0 blast radius.

## What to configure first

- Start with domain-wide essentials and security boundaries.
- Then establish Domain Controller, server, and workstation baselines.
- Then add user-state and user-experience controls.
- Add exceptions only after the default design is stable.
