# What's New in xEdit 4.1.5t - Complete Reference

- **Release Date & Build:** `2026-12-13` (Build `2026-12-11`, GitHub `TES5Edit/TES5Edit` `dev-4.1.6`, commit `063dd7521543617a84bfb998fe2664d6ed3aa59a`)
- **Shipped 64-bit Executables (Build `2026-12-11`, native x64 without `64` suffix):**
  - `xSFEdit.exe` (`45,663,744` B; `+588,288` B vs `4.1.5s`)
  - `xFOEdit.exe` (`45,701,120` B; `+588,288` B)
  - `xTESEdit.exe` (`45,660,672` B; `+588,288` B)
  - `xDump.exe` (`24,178,688` B; `+454,144` B)
  - `BSArchPro.exe` (`28,654,080` B; `+516,608` B)
  - `BSArch.exe` (`BSArch v1.1 x64`, `6,871,040` B; `+153,600` B)
  - `Sniff.exe` (`9,466,880` B; `-10,752` B)

---

## Starfield (`SF1`) Fixes & Definition Updates

- **`PERK` Activity Tree `ATAV` Persistence (`fc7411db`):** Editing a value inside a perk's activity tree (such as an activity's `Repetitions`) stays applied and writes into the activity's `Configuration` JSON on save (`esInternalLoad` guard), matching direct text edits.
- **Reflection String Tables Without Terminators (`008f172d`, `e1b6bbd3`, `48e95bc2`):** String lists with `dfNoStringListTerminator` (such as Starfield Reflection string tables saved by `xTranslator`) load and save cleanly without assertion failures; `Check for Errors` reports missing terminators only on lists that require one (`"String list has no terminator"`, contributed by `robertgk2017`).
- **`VMAD \ ScriptPropertyObject` Adds `PGRE` (`54c977e7`):** Adds `PGRE` (`PlacedGrenade`) to the valid script property signature allowlist, raising the Starfield allowlist to **71** signatures.
- **`Cleanup Injected` AI Package Fix (`71b5d72e`):** Cleaning injected references on an AI package whose location names an injected record no longer fails with an assertion error; the location resets to `"Near package start location"` while preserving its radius and collection index.
- **`Copy as disabled override into` Restricted to References (`21c8f8e8`):** `Referenced By` -> `Copy as disabled override into` is now offered only when every selected record is an actual placed reference (`REFR`, actor, or projectile), never on navmeshes or non-reference records such as `LCTN` (where bit 11 means `"Interior Cells Use Ref Location for world map player marker"`).
- **`TES4` Hidden `XEKD` (`Kept Deletions`) for Delta Patches (`a85f64b4`):** `Create Delta Patch` and `Merge into Master` now preserve kept deletions alongside removals using a hidden `XEKD` (`Kept Deletions`) subrecord in `TES4`. Unfinished delta patches and delta-on-delta patches are refused before touching disk.
- **`CTDA` Extended Sort Key (`robertgk2017`):** Adds `Comparison Value` to the condition extended sort key.
- **`LCTN` Interior `CELL` Grid Sentinel (`712f35b5`, `e20223ba`):** In `LCTN` `ACPR`/`LCPR`/`ACSR`/`LCSR` (`Persist Location` and `Special References`), `Grid X` and `Grid Y` are set to `32767` when the reference's World/Cell is an interior `CELL` rather than a worldspace, matching Creation Kit serialization.
- **`PACK` Definitions (`b2d8008c`, `9a43ce89`):** `PACK \ Procedure Tree \ PRCB` Flag 1 is identified as `Run Until All Children Complete`, and `PACK \ Package Template` adds a FormID filter offering only `Package Template` packages.

---

## General Improvements & Bugfixes

- **Save Error Record Naming (`robertgk2017`):** When an error stops a save while preparing or writing a record, the error message names the offending record.
- **Unopenable INI Archive Skipping (`xEdit` & `xDump`):** Unopenable archives listed in the game's `.ini` are reported and skipped instead of halting `xEdit` or `xDump` (`"Unexpected Error"`).
- **254-Master FormID Fix & `Compare To` Slot Validation (`73f919a3`, `99a0f9dc`):** Plugins with 254 masters preserve their own FormIDs above `xxxFFF` instead of truncating to 3 hex digits, 255-master plugins link records of their last master, and `Compare To` / plugin load validates ObjectIDs against light (`FE`) and medium (`FD`) slot bounds.
- **Immediate Conflict Color Refresh (`439fa3d6`):** Conflict colors refresh immediately after `Change Referencing Records`, `Change FormID`, `Renumber FormIDs`, or script reference rewrites.
- **`Compact FormIDs` Expert Injected-Record Options (`b8f62181`):** Adds `"Allow compact with injected records"` (keeps in-range injected records fixed and counts them as taken) and `"Renumber injected records outside the compact range"`, refusing when any affected plugin cannot be saved or a FormID does not fit its light/medium slot.
- **Duplicate Group Merging, CLI Guards & UI Fixes (`7b2ef3fc`, `d2157175`, `fafd5410`):** Repeated `World Children`, `Block`, `Sub-Block`, cell child, and duplicate top-level groups merge into one group; `-quickedit` and `-generateseq` refuse game executables up front; empty fixed-size subrecords save without access violations when `"Simple records"` is off; View tab right-click flags editor preserves unnamed bits; Log Analyzer, Localization Editor, and script text boxes render text again; and Morrowind (`TES3`) editing, delta patch/merge, INI BSA loading, and OpenMW `openmw.cfg` support were added.

---

## Breaking & Hardened Scripting (`JvInterpreter`) Changes

1. **`DefType` Enum Shift (`robertgk2017`):** `dtSubRecordRecursive` was inserted before `dtString`. Any script comparing `DefType` against a raw integer for `dtString` or later types must increment that number by `+1`; named constants are unaffected.
2. **Unsigned Hex Literals `$80000000`–`$FFFFFFFF` & `Word`/`DWord` (`c74a1678`):** Hex literals from `$80000000` through `$FFFFFFFF` now parse as unsigned `DWord` (`$FFFFFFFF` = `4294967295`, no longer `-1`). Assigning one directly to an `Integer`, `case` label, or `Integer` property raises an overflow error—wrap in `Integer($80000000)` when a signed `Integer` is needed. `Word` (`0..65535`), `DWord` (`0..4294967295`), and `Boolean` arrays now match Delphi semantics.
3. **Strict `var` Parameters (`1c9630fd`):** Passing anything other than a whole variable to a `var` parameter (record fields, array elements, object properties, string characters `s[i]`, function calls, or expressions) stops before execution with `"Only a whole variable can be passed as a var parameter"`. Copy the value through a local variable first.
4. **`RemoveNode` & `Compare To` Write Guards (`ba520c12`, `7864906f`):** `RemoveNode` refuses files, non-editable plugins/records/groups, `TES4` headers, and unremovable records/groups; scripts cannot write files loaded through `Compare To` (for example, via `SaveAs.pas`).
5. **Additional `JvInterpreter` Hardening:** `Format` whole-number, full-precision float, and non-zero-based array fixes; strict 33-argument / 10-dimension caps; safe record variable copying and strict record/array type enforcement; and `Ord`, `SetLength`, `InsertIntoArray`, `Delete`, `Insert`, `DateTimeToString`, and `AnsiExtractQuotedStr` fixes.
