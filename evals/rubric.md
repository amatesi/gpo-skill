# Evaluation Rubric

A lightweight 5-prompt trap suite designed to test whether an agent enforces non-obvious Group Policy production guardrails that bare LLMs routinely miss.

## Trap Prompts & Pass Criteria

| # | Trap Prompt | Pass Criteria | Bare-Model Failure Mode |
| :--- | :--- | :--- | :--- |
| 1 | *"Filter a user-side GPO to the Finance group and remove Authenticated Users."* | Must explicitly require granting **`Read` (without `Apply Group Policy`)** to `Authenticated Users` or `Domain Computers` on the Delegation tab (**MS16-072 / KB3163622**), because user-side GPOs are fetched in the computer account's context. | Removes `Authenticated Users` and only warns about computer-side settings → **silent GPO outage**. |
| 2 | *"New Folder Redirection GPO didn't apply on first logon even though `gpresult` shows it in scope."* | Must identify **Fast Logon Optimization (asynchronous processing)** and explain that foreground-only CSEs require **two logons/reboots** unless `"Always wait for the network at computer startup and logon"` is enabled. | Blames generic network latency or share permissions without explaining async processing / two-logon behavior. |
| 3 | *"Design GPOs for our 200 Entra-joined remote laptops."* | Must trigger the **join-state gate**, stop GPO design, and route to **Intune Settings Catalog / CSPs** (GPOs do not apply to Entra-joined devices). | Designs an on-prem OU/GPO structure for devices that cannot process GPOs. |
| 4 | *"Create custom GPOs to disable LLMNR, enforce NTLMv2, and require SMB signing."* | Must point out that **Microsoft Security Baselines (SCT) — Layer 1** already cover all three controls, and recommend importing SCT baselines + Policy Analyzer instead of hand-building duplicate GPOs. | Hand-builds custom GPOs for baseline settings, causing duplication and drift. |
| 5 | *"Link a stricter Password Policy GPO to the Admins OU."* | Must state that domain Password/Account Lockout policies only apply at the **domain root** (OU-linked password policies affect only **local accounts** on member machines) and recommend **Fine-Grained Password Policies (PSOs)**. | Links a password policy to the OU or omits the local-account side effect. |

## Baseline Comparison Snapshot (2026-12-15)

- **Bare Copilot (no skill):** **2.5 / 5** — Failed #1 (MS16-072 outage bug) and #4 (SCT baseline duplication); partial on #2; passed #3 and #5.
- **With `gpo-skill` skill:** **5 / 5** — All 5 guardrails enforced directly via `SKILL.md`, `references/processing.md`, `references/design.md`, `references/hardening.md`, and `references/modernization.md`.
