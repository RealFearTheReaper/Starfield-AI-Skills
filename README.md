<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/workflow-dark.svg">
  <img alt="Starfield AI Skills installation and ground-truth Creation Engine 2 modding workflow" src="assets/workflow-light.svg" width="100%">
</picture>

# Starfield AI Skills

Public, reusable Agent Skills for Starfield Creation Engine 2 modding. Give your AI assistant verified rules for xEdit / SF1Edit reference lookups, JvInterpreter Pascal scripting, Papyrus API safety, and Nexus / Creations release packaging. Works in Gemini, Google Antigravity, Claude Code, Cursor, and any compatible AI agent harness.

## Included Skills

| Skill | Focus |
| :--- | :--- |
| `skills/starfield-xedit-reference` | Ground-truth xEdit / SF1Edit (up to v4.1.5t) reference, Creation Engine 2 plugin/subrecord/FormID rules, Pascal Edit Script invariants, and BSArch v1.1 x64 packaging. |
| `skills/sf1edit-pascal-scripting` | Hardened JvInterpreter Pascal (`.pas`) scripting idioms, Starfield 1.16.x subrecord layouts (`OMOD`, `INNR`, `APPR`/`KWDA`, `PERK`, `COBJ`, `QUST VMAD`), zero-master-leakage cloning, and isolated PowerShell 7 staging launchers. |
| `skills/starfield-papyrus-and-release-discipline` | Starfield Papyrus (`.psc`/`.pex`) API verification, console-safe logging (`Message.Show()` over `DebugOnly`), Bethesda IP commit boundaries, Nexus/Creations pre-release packaging gates, and an optional drop-in rule template (`templates/`). |

## Quick Install

Install with the Skills CLI:

```bash
npx skills add RealFearTheReaper/Starfield-AI-Skills
```

Or copy all skills directly into `~/.gemini/skills` with PowerShell 7:

```powershell
git clone --depth 1 https://github.com/RealFearTheReaper/Starfield-AI-Skills.git "$env:TEMP\Starfield-AI-Skills"
Get-ChildItem -LiteralPath "$env:TEMP\Starfield-AI-Skills\skills" -Directory | Copy-Item -Destination "$env:USERPROFILE\.gemini\skills" -Recurse -Force
```

You can also download the [latest release ZIP](https://github.com/RealFearTheReaper/Starfield-AI-Skills/releases/latest) and upload any skill folder under `skills/` in Gemini's **Skills Manager**.

For general-purpose AI, developer workflow, and UI/UX skills, see [RealFearTheReaper/Shared_AI_Skills](https://github.com/RealFearTheReaper/Shared_AI_Skills).

## License

MIT License. See [LICENSE](LICENSE).
