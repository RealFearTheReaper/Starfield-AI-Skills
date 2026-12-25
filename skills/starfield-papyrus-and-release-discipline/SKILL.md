---
name: starfield-papyrus-and-release-discipline
license: MIT
description: >-
  Enforces Starfield Creation Engine 2 Papyrus (.psc/.pex) API verification,
  console-safe logging, Bethesda game IP commit boundaries, and Nexus/Creations
  pre-release packaging gates. Use whenever authoring, editing, or reviewing
  Starfield Papyrus scripts, packaging Bethesda Creations or Nexus releases,
  triaging Starfield game updates, or checking mod repository IP hygiene.
---

# Starfield Papyrus, IP Hygiene & Pre-Release Discipline

Keep Starfield Papyrus scripts free of Skyrim/Fallout 4 API hallucinations, safe on Xbox and PlayStation, compliant with Bethesda IP boundaries, and clean before publishing to Nexus Mods or Bethesda Creations.

## When to Use

- Authoring, editing, debugging, or reviewing Starfield Papyrus (`.psc` / `.pex`) scripts.
- Packaging a Starfield mod archive for Nexus Mods or Bethesda Creations.
- Checking a mod repository or release archive for accidental Bethesda IP leaks.
- Triaging mod compatibility after a Starfield game update.

## 1. Papyrus Lookup & Linting

- **Verify every unfamiliar Starfield API call:** Look up functions, events, and properties before using them instead of guessing from Skyrim or Fallout 4 memory.
  - **If `sf-papyrus-ref` MCP is available:** Use `papyrus_lookup` / `papyrus_script`, treating `found: false` as invalid unless defined in the project's own scripts or a verified SFSE/Cassiopeia extender. Run `papyrus_check` on modified `.psc`/`.pex` files (with `creations: true` for Bethesda Creations targets).
  - **Standalone fallback (no MCP):** Inspect the local Creation Kit base script headers (`<StarfieldDataDir>\Scripts\Source\Base\*.psc`) directly, or ask the user to paste the relevant function signature before writing code.
- **Hard errors vs. warnings:** Treat `BetaOnly` calls as hard errors, and review any `Latent` calls placed inside `While` loops to avoid frame stalls or runaway script threads.
- **CE2-specific defaults:** Use `ActorValue` (`AVIF`) properties (never string names), mark immutable Creation Kit form properties `Const` to avoid save bloat, and prefer event-driven `StartTimer()` / `OnTimer` over `Utility.Wait()` loops.

## 2. Papyrus Logging & Console Safety

- Prefix every `Debug.Trace` call with the mod's short tag (for example, `[MyMod]`).
- Gate any PC-only on-screen debug output behind a `"Show Debug Messages (PC only)"` gameplay option that defaults to **Off**.
- Use `Message` records (`Show()`) for player-facing text. Never rely on `Debug.Notification` or `Debug.MessageBox` for gameplay feedback (`DebugOnly` calls silently no-op on Xbox and PlayStation).
- Never compile Papyrus scripts with `-release` (it strips troubleshooting logs needed for user support).

## 3. Game IP & Commit Boundaries

- **Safe to commit and share:** Original `.psc` scripts and code, plugin format facts, FormIDs/EditorIDs, and symbol names.
- **Never commit, upload, or share:** Bethesda `.exe`/`.esm`/`.ba2` game files, official Creation Kit `.psc` sources, decompiled vanilla scripts, local Papyrus reference databases (such as `%LOCALAPPDATA%\sf-papyrus-ref\local.json`), generated reference HTML exports, or Ghidra `.gpr`/`.gzf` project files.

## 4. Pre-Release Packaging Gate & Update Triage

- Ship **one plugin per release archive**. Exclude loose `.psc` source files from standard player release zips unless intentionally shipping an optional source package.
- **Bethesda Creations requirements:** Upload `.esm` (never `.esp`), verify `papyrus_check` with `creations: true` (if available), and run `sf-mod-check release <zip> --profile creations` (if `sf-mod-check` is installed).
- **Pre-Ship Plugin & BA2 Hygiene Gate (`starfield-xedit-reference` Standard):** Confirm `.esm` format, right-sized scale flag (`FE`/`FD`/Full), non-blank `TES4.CNAM` + `TES4.SNAM` (`vX.Y.Z - <Description>`), clean/sorted transitive masters, `0` unintentional ITMs/UDRs, `0` `xSF1Edit` `Check for Errors`, valid `<Plugin> - Main/Textures[_xbox|_ps].ba2` naming (zero empty BA2s), and a clean `sf-mod-check release <zip> --profile creations` pass.
- **Pre-handoff checks:** Verify README, credits/permissions, and clean test-session logs before handing off the archive for upload.
- **Optional CLI tooling (if installed):**
  - `sf-mod-check`: Run `release <zip> --profile creations` on pre-upload zips, `diff` on mod version updates, and `triage` on third-party downloads (read-only).
  - `sf-patch-day`: Run `dlls` after Starfield game updates to check SFSE plugin/Address Library readiness, `drift` to detect whether a game patch altered records, quest stages, or functions used by your mods, and `creations` to diff `ContentCatalog.txt`.

## Optional Companion Rule

If your AI harness supports always-on or model-decision global rules (such as Google Antigravity, Cursor, or Claude Code), drop `templates/starfield_papyrus_and_release_discipline.md` into your rules directory.

## Invariants (Do Not Break)

- **Zero Hallucinated Papyrus APIs:** Never invent or borrow Skyrim/Fallout 4 Papyrus functions without verifying them against `sf-papyrus-ref` or Starfield base `.psc` headers.
- **Console-Safe Player Output:** Never rely on `Debug.Notification` or `Debug.MessageBox` for gameplay feedback; use `Message.Show()` and keep `Debug.Trace` prefixed without `-release`.
- **Strict Bethesda IP Boundary:** Never commit or upload official Bethesda game files, vanilla `.psc` sources, decompiled vanilla scripts, or Ghidra project files.
- **Creations `.esm` & Single-Plugin Gate:** Never ship `.esp` files for Bethesda Creations or bundle stray `.psc` sources in player release archives.
