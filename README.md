<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/workflow-dark.svg">
  <img alt="Starfield AI Skills installation and ground-truth Creation Engine 2 modding workflow" src="assets/workflow-light.svg" width="100%">
</picture>

# Starfield AI Skills

Public, reusable Agent Skills for Starfield Creation Engine 2 modding. Give your AI assistant verified rules for xEdit / SF1Edit (`v4.1.5t`) reference lookups, `JvInterpreter` Pascal scripting and static pre-flight linting, Papyrus API safety, and Nexus / Creations release packaging. Works in Gemini, Google Antigravity, Claude Code, Cursor, and any compatible AI agent harness.

## Included Skills

| Skill | Focus |
| :--- | :--- |
| `skills/starfield-xedit-reference` | Unified ground-truth xEdit / SF1Edit (up to `v4.1.5t`) & Creation Engine 2 reference, Plugin & BA2 Hygiene Standard, `references/sf1edit_pascal_cookbook.md` (copy-pasteable `JvInterpreter` templates, `CTDA`/`VMAD`/`OMOD`/`PERK` subrecord idioms, VCL `TListView` dialogs, isolated staging), `scripts/lint_xedit_pascal.py` static linter (plus `tools/Test-XEditPascalScript.ps1` for PowerShell 7), and `templates/sf1edit_scripting_discipline.md`. |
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

To run the bundled static pre-flight linter on custom xEdit `.pas` scripts before opening `xSF1Edit`:

```powershell
python "$env:USERPROFILE\.gemini\skills\starfield-xedit-reference\scripts\lint_xedit_pascal.py" "C:\Path\To\Edit Scripts\_MyPatch.pas"
```

You can also download the [latest release ZIP](https://github.com/RealFearTheReaper/Starfield-AI-Skills/releases/latest) and upload any skill folder under `skills/` in Gemini's **Skills Manager**.

For general-purpose AI, developer workflow, and UI/UX skills, see [RealFearTheReaper/Shared_AI_Skills](https://github.com/RealFearTheReaper/Shared_AI_Skills).

## License

MIT License. See [LICENSE](LICENSE).
