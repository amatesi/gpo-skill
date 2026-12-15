# gpo-skill

A self-contained, publishable Agent Skill (`skills/gpo-skill/`) built around production-safe Active Directory Group Policy best practices — covering design, troubleshooting, two-layer security hardening, and Hybrid/Intune coexistence.

## Top 3 Features

- **◆ Production-Safe Guardrails:** Enforces a strict delivery contract on every recommendation (link location, MS16-072 `Read` permissions, Link Order 1 / `Enforced` precedence, Fast Logon Optimization caveats, validation commands, and safe rollback) plus Tier 0 GPO ACL awareness.
- **◆ Two-Layer AD Hardening Model:** Separates **Layer 1 (Microsoft Security Baselines / SCT)** from **Layer 2 (PingCastle / Locksmith overlays)** so teams do not duplicate baseline effort while still closing real gaps (PowerShell Transcription, USB PnP auditing, mDNS, IPv6 RA, Kerberos AES/FAST, LDAP Channel Binding, DC Print Spooler, WDAC/AppLocker/SRP, modern Windows LAPS, BitLocker AD/Entra escrow, WHfB Cloud Trust).
- **◆ Battle-Tested Tooling & RMM-Grade Script:** Integrates established AD audit tools (**GPOZaurr**, **PingCastle**, **Locksmith**, **Policy Analyzer**, native `Get-GPOReport`) and ships an audit-first, RMM-grade IPv6 Router Discovery hardening script (`Disable-IPv6RouterDiscovery.ps1`) with pre-flight checks, backup logging, and deterministic exit codes (`0`/`1`/`2`).

## Who It's For

- **Brownfield AD / Windows sysadmins** inheriting 10-year-old domains — diagnosing silent MS16-072 failures, hunting legacy `cpassword` XMLs, fixing slow logons, and closing PingCastle findings safely.
- **Hybrid / Intune migration engineers** — gating Entra-joined / remote laptops away from GPO, exporting GPOs for Intune Group Policy Analytics, and preventing `MDMWinsOverGP` dual-management drift.
- **Security consultants & homelab builders** — producing repeatable Tiered OU + GPO architectures and audit-first hardening plans.

## Why Use It vs. Why Not

| Use This Skill When... | Skip This Skill When... |
| :--- | :--- |
| You manage AD-joined servers, workstations, VDI, or Hybrid Entra-joined estates with GPOs. | Your estate is 100% cloud-native Entra-joined + Intune (GPOs do not apply). |
| You want agents to enforce MS16-072, rollback steps, and SCT-vs-overlay separation automatically. | You want an unattended AI bot directly mutating production Tier 0 Active Directory. |
| You want established AD audit workflows (`GPOZaurr`, `PingCastle`, `Policy Analyzer`) paired with structured GP guidance. | You need a full CIS/STIG automated compliance scanner rather than operational GP guidance. |

## Quickstart Workflows

### Option A — Production-Safe Pattern (Recommended for Real Domains)

1. **Install the skill** into your coding agent (see Manual Install below).
2. **Audit read-only from a PAW:** Run `Invoke-GPOZaurr -Type All` (from [GPOZaurr](https://github.com/EvotecIT/GPOZaurr)) or **PingCastle** and pass sanitized findings to the agent.
3. **Design & plan:** Ask the agent for OU/GPO changes, hardening overlays, or an Intune migration plan — it will output link targets, MS16-072 filtering, validation commands, rollback steps, and reviewable PowerShell.
4. **Review & promote:** Human reviews the script/PR, pilots in a test OU, validates with `gpresult /h report.html`, then promotes to production.

### Option B — Homelab / Sandbox MCP Route (Fast, Hands-Off)

> **WARNING — LAB / DISPOSABLE DOMAINS ONLY:** Pointing an autonomous MCP server with Domain Admin or GPO-write credentials at a production Active Directory is a Tier 0 security anti-pattern. If your boss or security team finds out you gave an AI agent unattended write access to production AD, you will rightly be in trouble. Use this workflow **only** in isolated homelabs or disposable test ranges.

1. **Snapshot your lab DC VM** first for instant rollback.
2. **Install this skill** in your agent and connect a local PowerShell/Windows/AD MCP server (or run the agent on a lab jump box with RSAT `GroupPolicy` and `ActiveDirectory` modules).
3. **Scaffold or harden in one prompt:** e.g., *"Scaffold a Tiered OU structure and baseline GPOs for `lab.local`, then verify with `Invoke-GPOZaurr -Type All`."*
4. **Verify & iterate:** Review the `GPOZaurr` / `gpresult /h` output on the lab DC; revert the VM snapshot if anything breaks.

## Layout & Included Scripts

```text
gpo-skill/
├─ README.md
├─ evals/
│  └─ rubric.md                    # 5-prompt trap rubric comparing bare models vs. skill-assisted output
├─ site/                           # Astro static docs site (gpo-skill.pwrusr.com) on Cloudflare Workers
└─ skills/
   └─ gpo-skill/
      ├─ SKILL.md
      ├─ references/
      │  ├─ design.md
      │  ├─ processing.md
      │  ├─ user-state.md
      │  ├─ gpmc.md
      │  ├─ agpm.md
      │  ├─ operations.md
      │  ├─ hardening.md
      │  └─ modernization.md
      └─ scripts/
         └─ Disable-IPv6RouterDiscovery.ps1 # Audit-first (-AuditOnly), RMM-grade IPv6 RA hardening for IPv4-only networks
```

## Manual Install

The publishable skill lives in `skills/gpo-skill/` (package its contents so the archive root starts with `SKILL.md`). See [`evals/rubric.md`](evals/rubric.md) for the 5-prompt trap benchmark comparing bare LLM output against skill-assisted output.

- **Claude Code:** Copy `skills/gpo-skill/` to `~/.claude/skills/gpo-skill/`.
- **Codex CLI:** Copy `skills/gpo-skill/` to `~/.codex/skills/gpo-skill/`.
- **Antigravity:** Copy `skills/gpo-skill/` to `~/.gemini/antigravity/skills/gpo-skill/`.
