---
trigger: model_decision
description: "Apply whenever authoring, editing, or reviewing Starfield Papyrus (.psc/.pex) scripts, packaging Bethesda Creations or Nexus releases, or enforcing Starfield game IP and commit boundaries."
---

# Starfield Papyrus, IP Hygiene & Pre-Release Discipline

## 1. Papyrus Lookup & Linting
- Verify unfamiliar Starfield Papyrus calls via `sf-papyrus-ref` (`papyrus_lookup` / `papyrus_script`, if available) or local Creation Kit `Scripts\Source\Base\*.psc` headers instead of guessing from Skyrim/FO4 memory.
- Run `papyrus_check` on modified `.psc`/`.pex` files (`creations: true` for Bethesda Creations targets) when available. Treat `BetaOnly` calls as hard errors and review `Latent` calls inside `While` loops.

## 2. Papyrus Logging & Console Safety
- Prefix every `Debug.Trace` call with the mod's short prefix (for example, `[MyMod]`).
- Gate PC-only debug on-screen output behind a `"Show Debug Messages (PC only)"` gameplay option that defaults to **Off**.
- Use `Message` records (`Show()`) for player-facing text - never rely on `Debug.Notification` or `Debug.MessageBox` for gameplay feedback (`DebugOnly` calls silently no-op on Xbox and PlayStation).
- Never compile Papyrus scripts with `-release` (it strips troubleshooting logs).

## 3. Game IP & Commit Boundaries
- **Shareable:** Original scripts/code, plugin format facts, FormIDs/editor IDs, and symbol names.
- **Never commit, upload, or share:** Bethesda `.exe`/`.esm`/`.ba2` files, official Creation Kit `.psc` sources, decompiled vanilla scripts, `%LOCALAPPDATA%\sf-papyrus-ref\local.json`, `sf-papyrus-ref` HTML exports, or Ghidra `.gpr`/`.gzf` project files.

## 4. Pre-Release Packaging Gate & Update Triage
- Ship one plugin per release archive; exclude loose `.psc` source files unless intentionally shipping an optional source package.
- Bethesda Creations uploads must use `.esm` (never `.esp`), pass `papyrus_check` with `creations: true` (if available), and pass `sf-mod-check release <zip> --profile creations` (if `sf-mod-check` is installed).
- **Pre-Ship Plugin & BA2 Hygiene Gate (`starfield-xedit-reference` Standard):** Confirm `.esm` format, right-sized scale flag (`FE`/`FD`/Full), non-blank `TES4.CNAM` + `TES4.SNAM` (`vX.Y.Z - <Description>`), clean/sorted transitive masters, `0` unintentional ITMs/UDRs, `0` `xSF1Edit` `Check for Errors`, valid `<Plugin> - Main/Textures[_xbox|_ps].ba2` naming (zero empty BA2s), and a clean `sf-mod-check release <zip> --profile creations` pass.
- Verify README, credits/permissions, and clean test-session logs before handing off for upload.
- When installed, use `sf-mod-check` (`release <zip> --profile creations`, `diff`, `triage`) and `sf-patch-day` (`dlls`, `drift`, `creations`) for pre-release checks and post-update triage.
