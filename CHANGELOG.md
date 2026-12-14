# Changelog

All notable changes to this project are documented in this file.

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
