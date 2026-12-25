# Changelog

All notable changes to this project are documented in this file.

## [v1.3.4] - 2026-12-24

### Added
- `skills/*`: Added installer-readable SPDX `license: MIT` YAML frontmatter to `starfield-papyrus-and-release-discipline` and `starfield-xedit-reference` matching the repository root `LICENSE` (`arXiv:2612.36540`).

## [v1.3.3] - 2026-12-22

### Fixed
- Scope `-z:lz4f` in `skills/starfield-xedit-reference/references/xedit_415r_whatsnew.md` explicitly as Skyrim `-sse`-only (`never` use `-z:lz4f` on Starfield `-sf1`/`-sf1dds`), matching `SKILL.md` and `CHANGELOG.md`.

## [v1.3.2] - 2026-12-20

### Fixed
- Correct `BSArch v1.1 x64` Starfield `-sf1` codec rule in `starfield-xedit-reference` (`-z:lz4f` is `-sse` `.bsa` only and throws `EInvalidArguments` on `-sf1`; use uncompressed `stored` for `.pex` scripts or `-z:zlib` `BTDX v2` on non-script assets).

## [v1.3.1] - 2026-12-15

### Changed
- `skills/starfield-xedit-reference`: Disallowed `-z:lz4` on `-sf1` General `.ba2` archives (`BSArch v1.1 x64` writes headerless raw LZ4 in `BTDX v3`, causing `Error reading script header from store`; use `-z:lz4f` or uncompressed `stored`) while keeping `SKILL.md` strictly `< 24,000` bytes.
- `skills/starfield-xedit-reference/references/sf1edit_pascal_cookbook.md`: Added 3 verified `4.1.5t` rules (inline `IntToHex(GetLoadOrderFormID(rec), 8)` instead of signed `Integer` assignment, `REFL` `wbCopyElementToFile` pre-check guard, and pre-edit `Check(src)` baseline diffing).
- `skills/starfield-xedit-reference/scripts/lint_xedit_pascal.py` & `tools/Test-XEditPascalScript.ps1`: Added static check flagging `:= GetLoadOrderFormID(` assignments that overflow 32-bit signed `Integer` on `FE`/`FD` FormIDs.

## [v1.3.0] - 2026-12-14

### Added
- `skills/starfield-xedit-reference`: Added `references/sf1edit_pascal_cookbook.md` (copy-pasteable `4.1.5t` Small Master builder skeleton, `CTDA - CTDA` / `dfSorted` `VMAD` / 8-child `OMOD` / `PERK` / `KWDA` subrecord idioms, non-virtual `TListView` dialog builder avoiding `TListBox.Selected[i]` and `TListColumn.DoChange` RVA `0x3aee90` crashes, and isolated PowerShell 7 staging), `scripts/lint_xedit_pascal.py` and `tools/Test-XEditPascalScript.ps1` (cross-platform Python 3 + PowerShell 7 deterministic static pre-flight `.pas` linters), and `templates/sf1edit_scripting_discipline.md`.

### Changed
- `skills/starfield-xedit-reference`: Unified `sf1edit-pascal-scripting` into `starfield-xedit-reference` as a single self-contained multi-file skill (`SKILL.md`, `references/`, `scripts/`, `templates/`), incorporating `xEdit 4.1.5t` (`s547`, `063dd752`) deep source/executable audit findings (`29` runtime-scriptable `VMAD` hosts, `68` bindable `ScriptPropertyObject` targets including `PGRE`, all `6` Starfield leveled lists including `LVSC` capped at `255`, `JvInterpreter` adapter window `15,860,568..16,296,974`, and safe `TES4.CNAM`/`SNAM` vs. `XEKD` header boundaries).
- Updated `assets/workflow-dark.svg` and `assets/workflow-light.svg` step cards to `v4.1.5t`.

### Removed
- Retired standalone `skills/sf1edit-pascal-scripting` directory in favor of the unified `skills/starfield-xedit-reference` package so xEdit definitions and Pascal scripting rules never drift apart.

## [v1.2.1] - 2026-12-14

### Added
- `skills/starfield-xedit-reference`: Added `references/xedit_415t_whatsnew.md` covering xEdit `4.1.5t` (Release `2026-12-13`, Build `2026-12-11`, commit `063dd752`) Starfield fixes, general improvements, and breaking `JvInterpreter` changes.

### Changed
- `skills/starfield-xedit-reference`: Bumped baseline to xEdit / SF1Edit `v4.1.5t` (71 `VMAD` signatures with `PGRE`, `PERK` `ATAV` persistence, Reflection string tables, `XEKD` kept deletions, `4.1.5t` `JvInterpreter` breaking changes) and upgraded `TES4.CNAM`/`SNAM` Pascal mutation from `UNVERIFIED` to verified `[PASS]` on `SF1Edit 4.1.5t x64`.
- `skills/sf1edit-pascal-scripting`: Bumped baseline to `4.1.5t`, documented `4.1.5t` Pascal breaking changes (`DefType` shift, unsigned `$80000000`-`$FFFFFFFF` hex literals, strict whole-variable `var` params, `RemoveNode` / `Compare To` guards), and upgraded `TES4.CNAM`/`SNAM` Pascal mutation to verified `[PASS]`.

## [v1.2.0] - 2026-12-14

### Added
- `skills/starfield-xedit-reference`: Added the canonical `Starfield Plugin & BA2 Hygiene Standard` (`TES4.CNAM`/`SNAM` metadata, `.esm` scale discipline, `Clean Masters`/`Sort Masters`, naming/collision hygiene, and CK `1.16.244.0` / `sf-mod-check` `.ba2` rules) plus mandatory curated reference notebook verification before web search or `UNVERIFIED` tagging.
- `skills/sf1edit-pascal-scripting`: Added pre-deploy validation hook enforcing `TES4.CNAM`/`SNAM` population, `CleanMasters`/`SortMasters`, and `0`-error `Check for Errors` on scripts creating plugins via `AddNewFileName`.
- `skills/starfield-papyrus-and-release-discipline`: Added compact Pre-Ship Plugin & BA2 Hygiene Gate pointing to `starfield-xedit-reference` across `SKILL.md` and `templates/starfield_papyrus_and_release_discipline.md`.

### Changed
- `skills/starfield-xedit-reference`: Incorporated custom `.pas` 7-bit ASCII/CRLF, `InputQuery` empty-string guard, top-of-file version header, and Small Master `.esm` creation rules.
- `skills/starfield-papyrus-and-release-discipline`: Fixed `sf-mod-check` release CLI example from `--creations` to `--profile creations`.

## [v1.1.0] - 2026-12-14

### Added
- `skills/sf1edit-pascal-scripting`: Portable JvInterpreter Pascal (`.pas`) scripting reference, Starfield 1.16.x subrecord idioms, zero-master-leakage cloning, and isolated PowerShell 7 staging patterns.
- `skills/starfield-papyrus-and-release-discipline`: Portable Starfield Papyrus API verification, console-safe logging, Bethesda IP commit boundaries, Nexus/Creations packaging gates, and companion rule template (`templates/starfield_papyrus_and_release_discipline.md`).

### Changed
- Updated `README.md` skill table and installation instructions to cover all three Starfield modding skills.

## [v1.0.0] - 2026-12-06

### Added
- Initial dedicated Starfield modding skills repository migrated from `RealFearTheReaper/Shared_AI_Skills`.
- `skills/starfield-xedit-reference` (`SKILL.md` and `references/`).
