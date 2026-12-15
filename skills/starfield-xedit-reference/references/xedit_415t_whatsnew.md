# What's New in xEdit 4.1.5t - Complete Reference

- **Build & Source:** `xEdit / SF1Edit 4.1.5t` (Build `s547`, commit `063dd752`, built `2026-12-11` / released `2026-12-13`; native x64 executables without `64` suffix: `xSFEdit.exe` `45,663,744` B, `xFOEdit.exe` `45,701,120` B, `xTESEdit.exe` `45,660,672` B, `xDump.exe` `24,178,688` B, `BSArchPro.exe` `28,654,080` B, `BSArch.exe` `6,871,040` B, `Sniff.exe` `9,466,880` B).
- **Adapter Registration Region (`xSFEdit.exe` `4.1.5t`):** `JvInterpreter` / `wbScriptAdapter` UTF-16LE symbol registration spans char offsets `15,860,568..16,296,974` (safe scan window `15,850,000..16,350,000`; `0` existing symbols removed, `dtSubRecordRecursive` added).

## Starfield (`SF1`) Specific Changes & Definition Updates

- **`VMAD \ ScriptPropertyObject` Expanded (`70 -> 71`, Undocumented in `WhatsNew`, Source & `.exe` Verified):** Added `PGRE` (Placed Grenade/Projectile) between `PERK` and `PHZD` in `wbScriptObjectSignatures` (`71` allowed signatures total; **68** bindable targets after excluding `NULL`, `PKIN`, and `PLYR`).
- **Perk Activity Tree Edits Persisted (`wbDefinitionsSF1.pas`):** Editing virtual values inside a Starfield `PERK` activity tree (such as `Repetitions`) is no longer lost on reload; `esInternalLoad` guards preserve edits serialized back into `ATAV` `Configuration` JSON.
- **Reflection String Tables Without Null Terminator (`wbDefinitionsReflection.pas`):** Starfield Reflection string tables carry `dfNoStringListTerminator` and read/save as stored without assertion failures (fixing save failures on plugins touched by xTranslator). `Check for Errors` still flags legacy lists requiring a terminator as `"String list has no terminator"`.
- **`Cleanup Injected` on AI Packages (`PACK`):** No longer aborts with an assertion on 4-field `PLDT` package locations naming an injected record; resets location to `"Near package start location"` while preserving radius and collection index.
- **`Copy as disabled override into` Guard:** Offered strictly when every selected record is a placed reference (`REFR`, actor, or projectile) and never on `LCTN` or navmeshes, preventing accidental bit-11 corruption on non-reference records (on Starfield `LCTN`, bit 11 is `"Interior Cells Use Ref Location for world map player marker"`).
- **Hidden `TES4 \ XEKD` Subrecord (`Kept Deletions`):** Added internal-only `XEKD` (`wbNeverShow`, `cpIgnore`, `dfInternalEditOnly`, version `1` + FormID array) to `TES4` so `Create Delta Patch` and `Merge into Master` preserve intentional deletions.
- **Definition Refinements:**
  - `CTDA` extended sort key now includes `Comparison Value` (`wbStructExSK(CTDA, [3,5,6,7], [2], ...)`), and inner `CTDA` nodes inside `Condition` display as `CTDA - CTDA`.
  - `PACK \ Procedure Tree \ PRCB` flag bit 1 named `Run Until All Children Complete`; `PACK \ PKCU \ Package Template` dropdown filtered strictly to `Package Template` (`Type = 19`) records (`wbPACKTemplateFilter`) with `PKCU` marked required.
  - `LCTN` (`ACPR`, `LCPR`, `ACSR`, `LCSR`) sets `Grid X` and `Grid Y` to `32767` when `World/Cell` links an interior `CELL`, matching Creation Kit output.
  - FormID dropdown filters (`wbVMADObjectFilter`, `wbCELLRegionFilter`, `wbREFRTeleportFilter`, `wbPACKTemplateFilter`) are strictly enforced and preserved on clone.
- **Undocumented `4.1.5t` Source-Verified Fixes Affecting Starfield:**
  - **`REFR` Persist Location Check Hardening (`d0454037`, `wbREFRPersistLocToStr`):** `Check for Errors` now warns when a placed reference's `CELL` and `WRLD` have no location at all, detects circular `PNAM` parent-location chains, and null-guards links. Seeing new persist-location warnings in `4.1.5t` reflects stricter checking rather than new plugin corruption.
  - **`PNDT` Deleted-Planet Guard (`c83f82c5`, `wbPNDTAfterLoad`):** Exits early on deleted `PNDT` records and null/bounds-guards `CNAM`/`EOVR` entries.
  - **Wwise Wrapped GUID Lookup (`1e3b044d`, `wbWwiseGuidToStr`):** Fixes GUID resolution on subrecord-wrapped Wwise sound fields.
  - **Locale-Invariant Light Radius (`eb0fb76c`, `wbREFRRadiusToStr`):** Uses invariant `TryStrToFloat` on Starfield `LIGH \ DAT2\Radius`, preventing decimal-separator failures on non-US Windows locales.
  - **Container Lineage Guard (`52398f43`, `de709d7a`, `TwbContainer.IsInLineageOf`):** Refuses assigning a `wbRStruct` or `wbRArray` from itself, an ancestor, or (for whole-container assignment) a descendant while allowing indexed descendant copies into an array.

## Core Engine, Master, FormID & Save-Safety Updates

- **`Compact FormIDs` with Injected Records & Blueprint Guard:** Default still refuses plugins with records injected by other loaded mods. Expert option `"Allow compact with injected records"` preserves in-range injected IDs and refuses out-of-range ones (naming record + injector); `"Renumber injected records outside the compact range"` renumbers them and updates injecting/overriding plugins. Compacting hard-refuses if any affected plugin cannot be saved, explicitly including **Starfield Blueprint (`0x0800`) modules** (`fcrCompactInjectorNotSaveable`).
- **Save-Error Record Attribution:** Failed saves append `[in record <RecordName>]` to the error message.
- **254/255 Masters & Light/Medium Slot Checks:** Fixes FormID truncation above `xxxFFF` on 254-master plugins and links the 255th master properly; `Compare To` refuses files whose own ObjectID overflows its light/medium slot, and loading warns on out-of-slot ObjectIDs.
- **Repeated CK Groups Merged Cleanly:** Duplicate top-level, World Children, Block, Sub-Block, and Cell child groups merge into a single sorted group on load and regenerate worldspace `OFST` tables on save.
- **Archive & CLI Resilience:** `xEdit` and `xDump` log and skip unreadable `.ba2`/`.bsa` archives instead of aborting; `-quickedit` and `-generateseq` refuse the game `.exe` cleanly before loading modules.
- **UI & Companion Tools:** View tab right-click flag editor preserves unnamed set bits; conflict colors refresh immediately after `Change Referencing Records`, `Change FormID`, `Renumber FormIDs`, or script reference rewrites; mouse Back/Forward buttons are ignored behind modal dialogs; `BSArchPro.exe` (`5c243db3`) fixes `PreloadArchives` downward unload order; `BSArch.exe` has `0` source or CLI diffs (NexusDB runtime rebuild only).

## Pascal Scripting (`JvInterpreter`) Overhaul in `4.1.5t`

### Breaking & Tightened Checks
- **`dtSubRecordRecursive` `DefType` Shift:** Inserted before `dtString` in `TwbDefType`; raw numeric `DefType` comparisons from `dtString` onward shift by `+1`. Always use named `dt*` constants or `DefTypeAsText(...)`.
- **Strict Whole-Variable `var` Parameters (`1c9630fd`):** Passing a record field, array element, object property, `s[i]`, function call, or expression to a `var` parameter raises `"Only a whole variable can be passed as a var parameter"` (`ieWholeVariableRequired`). Pass via a local variable first.
- **Unsigned Hex Literals (`$80000000..$FFFFFFFF`, `c74a1678`):** Parse as unsigned `LongWord` (`$FFFFFFFF = 4294967295`, no longer `-1`). Assigning directly to `Integer`, `case` labels, or `Integer` properties overflows unless wrapped with `Integer($80000000)`.
- **Hard Table Caps:** Exceeding `33` arguments/parameters (including `Format`/`VarArrayOf` items) or `10` array dimensions raises `"Too many actual parameters"` / `"Invalid array dimension"`.
- **Record/Array Type Safety & Protected Writes:** Functions declared to return a record raise `"A function result of an Array or Record type is not implemented"` (`RsEInterpreter403`); incompatible record/array assignments raise `"Incompatible types"`; `RemoveNode` refuses files, `TES4` headers, read-only targets, and non-removable nodes; scripts cannot save `Compare To` files or unfinished delta patches.

### Fixed in `4.1.5t` (Previously Broken in `4.1.5s`)
- **`Format` Family (`OpenArrayFormat`):** `Format` (`%d`/`%u`/`%x`, `*`, full 64-bit float precision, dates, non-zero-based arrays), `FmtStr`, `StrFmt`, `StrLFmt`, and `FormatBuf` fixed. (Keep `+` concatenation with `IntToStr`/`IntToHex` when backwards compatibility with `4.1.5s` is needed.)
- **Strings, Arrays & Unsigned Types:** `s[i] := 'x'`, `Ord('a')`/`Ord(True)=1`, `SetLength` (strings and 1D arrays), `InsertIntoArray`/`DeleteFromArray`, `Delete`/`Insert` on Variant strings, `Word`/`DWord` unsigned wrap, `array of Boolean`, `StuffString`, record copies (`r2 := r`), and script-created `TRichEdit` text boxes fixed.

### Unfixed `xSFEdit.exe` VCL Traps (Executable-Verified in `4.1.5t`)
- **`TCustomListBox.Selected[i]`:** Still registered via non-indexed `AddGet`/`AddSet` (`0xFFF4`/`0xFFF2`), throwing `Not enough parameters`. Use a non-virtual multi-select `TListView` (`OwnerData := False`, `Items.Item[i].Selected`).
- **`TListColumn.DoChange` Nil-`FCollection` AV (RVA `0x3aee90`):** Still dereferences `Self.FCollection` without a nil check. Configure column width once at creation, never resize in `OnResize`, avoid re-entrant `OnSelectItem` on virtual lists, and set event handlers to `nil` before `Form.Free`.
- **Unregistered Symbols:** `crHourGlass`, `crDefault`, and `TScreen.WorkAreaWidth`/`WorkAreaHeight`/`DesktopWidth`/`DesktopHeight` exist in VCL RTTI outside the script adapter and raise `Undeclared Identifier` at runtime.
