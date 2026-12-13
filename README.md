<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/workflow-dark.svg">
  <img alt="Starfield AI Skills installation and ground-truth Creation Engine 2 modding workflow" src="assets/workflow-light.svg" width="100%">
</picture>

# Starfield AI Skills

Public, reusable Agent Skills for Starfield Creation Engine 2 modding. Give your AI assistant verified rules for xEdit / SF1Edit Pascal scripting, plugin auditing, and BA2 packaging. Works in Gemini, Google Antigravity, and any compatible AI agent harness.

## Included Skills

| Skill | Focus |
| :--- | :--- |
| `skills/starfield-xedit-reference` | Ground-truth xEdit / SF1Edit (up to v4.1.5s) reference, Creation Engine 2 plugin/subrecord/FormID rules, Pascal Edit Script invariants, and BSArch v1.1 x64 packaging. |

## Quick Install

Install with the Skills CLI:

```bash
npx skills add kalgsto/Starfield-AI-Skills
```

Or copy the skill directly into `~/.gemini/skills` with PowerShell 7:

```powershell
git clone --depth 1 https://github.com/kalgsto/Starfield-AI-Skills.git "$env:TEMP\Starfield-AI-Skills"
Get-ChildItem -LiteralPath "$env:TEMP\Starfield-AI-Skills\skills" -Directory | Copy-Item -Destination "$env:USERPROFILE\.gemini\skills" -Recurse -Force
```

You can also download the [latest release ZIP](https://github.com/kalgsto/Starfield-AI-Skills/releases/latest) and upload `skills/starfield-xedit-reference/` in Gemini's **Skills Manager**.

For general-purpose AI, developer workflow, and UI/UX skills, see [kalgsto/Shared_AI_Skills](https://github.com/kalgsto/Shared_AI_Skills).

## License

MIT License. See [LICENSE](LICENSE).
