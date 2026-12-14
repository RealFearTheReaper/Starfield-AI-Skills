# Changelog

All notable changes to this project are documented in this file.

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
- Initial dedicated Starfield modding skills repository migrated from `kalgsto/Shared_AI_Skills`.
- `skills/starfield-xedit-reference` (`SKILL.md` and `references/`).
