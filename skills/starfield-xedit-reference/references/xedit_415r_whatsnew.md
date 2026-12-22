# What's New in xEdit 4.1.5r (Through Hotfix 2) - Complete Reference

- **Shipped 64-bit Executables in `4.1.5r Hotfix 2` (native x64 without `64` filename suffixes):** `xSFEdit.exe` / `xSF1Edit.exe` (`44,960,256` B), `BSArch.exe` (`BSArch v1.1 x64`, `6,671,360` B), `BSArchPro.exe` (`28,015,104` B), `Sniff.exe` (`9,478,144` B), `xDump.exe` (`23,636,992` B), `xFOEdit.exe` (`44,997,120` B), `xTESEdit.exe` (`44,957,184` B).
- **Release & Hotfix Sequence (`#xedit-builds`):**
  1. **Base Release (`2026-11-15`):** `xEdit 4.1.5r.7z` (`25,669,485` bytes)
  2. **Hotfix 1 (`2026-11-15`):** `xEdit 4.1.5r treeview fix.7z` (`24,302,841` bytes) - fixes a scaling issue in the `Virtual TreeView` component when Windows display scaling differs from `100%`.
  3. **Hotfix 2 (`2026-11-15`):** `xEdit 4.1.5r hotfix 2.7z` (`24,302,262` bytes) - prevents lists from growing past their window edge on high-DPI rescaling (such as `150%` display scaling on the Module Selection dialog) and fixes `BSArchPro` trailing zero bytes in `assets.json` (by `robertgk2017`).
- **Scale & Contributors:** ~1,250 commits since `4.1.5q`. Contributors: ElminsterAU, robertgk2017, Jonathan Ostrus (jbostrus), eckserah, fireundubh, sheson, with thanks to Cobb.

---

## 1. Starfield (`SF1`) Specific Changes

- **Soundbank Rework:** Reworked Starfield soundbank names and handling with Wwise GUID indexing and lookup, support for additional soundbank files, and switch/state shown alongside its group (Jonathan Ostrus & robertgk2017).
- **`ONAM` Header Rules:** Starfield `TES4.ONAM` now lists overrides of **every master type** and **no own records**.
- **`QUST` Subrecord Order:** Swapped `FULL` and `Base Form Components` order on `QUST` records to match Creation Kit output (robertgk2017).
- **Merged Patch (Three-Way Merge):** Merged Patch now merges Starfield's nested NPC perks and container items using a three-way merge against each plugin's own master (keyword lists, which never merged properly, were removed).
- **Create Delta Patch, Compare To & Merge into Master:**
  - `Compare To` and `Create Delta Patch` now work against a **Starfield update module**.
  - A Starfield delta patch that would change the module's type is refused with a message before its masters are loaded.
  - A delta patch between two versions of a module, merged into the first with `Merge into Master`, produces the second in either order.
  - Records created in a delta patch belong to the delta patch's module from the start, and `Clean Masters` preserves that module and its masters.
  - Files loaded through `Compare To` can never be saved; `Create Delta Patch` ignores `Allow Make Partial` and aborts cleanly if delta load fails/terminates.
- **`xDump` Reference Output:** Fallout 4, FO4VR, Fallout 76, and **Starfield** references are dumped with the cell they belong to, matching the editor view.

---

## 2. All-Games Definitions, Conflict & Plugin Rules Affecting Starfield

- **255-Entry Leveled List Limit (`LVLI` / `LVLN` / `LVLP`):** Array definitions now enforce maximum counts; leveled lists are capped at **255** entries on TES5/SSE, FO4, FO76, and **Starfield (`SF1`)**. `Copy` copies no more entries than an array's maximum, and `Check for Errors` reports lists over `255`.
- **World Space Offset Tables (`OFST` & `CLSZ`):** Valid `OFST` cell-offset tables and **`CLSZ` cell-size grids** (Fallout 4 and later, including Starfield) are written on save by default (with a new Options checkbox), updating in-memory tables so stale tables cannot be saved.
- **Benign Conflict Classifications (`cpBenign`):** `OBND` (Object Bounds) and `MODT` differences alone are now `cpBenign` and no longer trigger conflict winners/losers on their own.
- **Additional Definition & Validation Fixes:**
  - `CTDA` conditions add `Run On` to their sort key.
  - `NAVI` prunes invalid `NVMI` entries.
  - `REFR \ XRDS` hints when Light Radius is too small; `ACHR / REFR \ Persist Location` error check added.
  - `REFR \ XTEL`, `CELL \ XCLR`, and `VMAD \ ScriptPropertyObject` gain FormID filters.
  - `MGEF \ DATA` union handling organized and fixed.
  - Partial Form support completed across supported record definitions.
- **Light (`FE`) & Medium (`FD`) Master Handling:**
  - `Compact FormIDs` takes an explicit goal: `light` or `medium`.
  - `Renumber` and `Inject` hold a light- or medium-flagged file strictly to its flag's FormID range, skip FormIDs injected by other files, and refuse FormID changes that do not fit the target's slot or use ObjectID `000`.
  - Reference the game master for hardcoded FormIDs in modules without extended range.
  - `Sort Masters` handles duplicate masters and masters whose index among their type changes; self-master modules are refused.
  - `Cleanup Injected` skips and reports targets that already hold the record.
  - Load order is strictly followed for a record's winner and its next master.

---

## 3. Pascal Scripting (`JvInterpreter`) & Bundled Script Changes

- **Subfolder `uses` Resolution (`#1496`, fireundubh):** Resolves a script's `uses` units relative to the running script so scripts organized in subfolders (`Edit Scripts\MyMod\...`) can load their own units directly.
- **Wrapped Keywords (`KWDA` & `KSIZ`):** `KWDA` and `KSIZ` now resolve directly for scripts operating on wrapped keywords.
- **New Pascal Functions & Arity Validation (robertgk2017):**
  - Added functions for an array's aligned rows and an aligned add.
  - Added `GetIsUpdate` and `SetIsUpdate`.
  - Added strict argument-count checks on file-type getters/setters and element value setters.
  - *(Note: `Edit Scripts\xEditAPI.pas` remains the `74,615`-byte IDE syntax stub; runtime signatures live in `Core\wbScriptAdapter*.pas`.)*
- **Read-Only & Removal Safety:**
  - Scripts can **no longer write to a record or file that is not editable** (game masters, `Compare To` copies, hardcoded files).
  - Scripts cannot start while the background loader is running.
  - Scripts cannot remove a plugin's file header (`TES4`).
  - `RemoveElement` (by index or element) and `RemoveByIndex` now remove a main record or group properly the same way `Remove` does (fixing stale record listings and crashes).
  - Script functions refuse wrong list, object, or index inputs with an error message rather than crashing with an access violation.
  - Assigning a record to itself in a script preserves its data.
  - Script exports no longer mark a plugin as saved; only the editor's own save marks a plugin saved.
- **Updated Shipped Scripts:**
  - `Remove duplicate references`: preserves referenced refs.
  - `Remove identical to previous override records`: skips `NAVI` and improves `LCTN` handling.
  - `Find cell in worldspace`: improved high-DPI / 4K UI scaling.

---

## 4. Saving, CLI, Steam Discovery & Engine Architecture

- **Safe Saving:**
  - A failed save never commits, never marks the file saved, never leaves a damaged partial file behind, and `Save As` preserves the target's existing bytes on failure.
  - Uncreatable save files in a batch are reported while remaining plugins continue; if saving as part of closing, the close aborts so work is not lost.
  - Preserves file edits if write resets modified state; preserves replaced plugin timestamps accurately; removes obsolete `.seq` files; fixes main records losing subrecords when storage was invalidated during initialization.
  - Prevents `Copy to Selected` / `Copy multiple rows` from writing into non-editable records or writing empty master names when dragging file headers.
- **Unattended CLI & Automation:**
  - Unattended CLI runs log failures and return a **non-zero exit code** instead of hanging on modal dialogs.
  - `-autoload` and `-autoexit` work in script mode (failing cleanly if the target script is missing or unreadable), `MasterUpdate`, `MasterRestore`, and `OnamUpdate`.
  - `-SortAndCleanMasters` CLI switch accepted.
- **Loading, Caches & Steam VDF Reader:**
  - Full Steam library and app manifest (`.acf` / `libraryfolders.vdf`) reader checks every Steam library (including custom non-default library paths) regardless of layout and survives missing/malformed manifest files (Jonathan Ostrus).
  - Skips `.git` folders when scanning loose `Data` folders.
  - Rebuilds unreadable/mismatched reference caches and saves them atomically; resource cache builds on its own background thread while plugins load; unregisters failed plugins' records from masters; refuses strings/records/compressed blocks that run past EOF.
- **Engine & UI Modernization:**
  - Engine decoupled from UI and single global game context (each record reaches its own game definition/context; saves load via a save context rather than as plugins).
  - Builds with **Delphi 13** (including Community Edition); updated `Virtual TreeView` (with Hotfix 1 & Hotfix 2 high-DPI window rescaling fixes), `JCL`, `vcl-styles-utils`, `JsonDataObjects`, and `lz4-delphi`.
  - **View & Search UX:** `Right Click > Edit` opens every editable field (single-line or multi-line dialog); column header clipboard copy menu (`#1495`); per-view hiding + `Hide Never Show` setting; grouped collapse checkbox tree in Options; dark-theme zebra stripes; `Referenced By` upgraded to Virtual TreeView (`Ctrl+C` copies load-order FormIDs, `Ctrl+Alt+C` copies names); safe close/shortcut/Windows-shutdown handling during active operations.

---

## 5. BSArch v1.1 x64 & BSArchPro Fixes (`4.1.5r Hotfix 2`)

- **`BSArch v1.1 x64` (`BSArch.exe` & `BSArchPro.exe`):**
  - Multi-source archive merging and overwriting via `+` (`BSArch.exe pack "d:\mod\main.ba2"+"d:\mod\update.ba2"+"d:\mod\data" "d:\mod\new.ba2" -sf1 -z:lz4 -split:4`).
  - Explicit compression codecs (`-z:zlib`, `-z:lz4`, and Skyrim `-sse`-only `-z:lz4f` - never use `-z:lz4f` on Starfield `-sf1`/`-sf1dds`; strings and audio except `.fuz` stay uncompressed), archive size splitting (`-split:N`), wildcard file masks (`-f:filters`), data deduplication (`-share:yes|no`, default `yes`), and multithreading (`-mt:yes|no`, default `yes`).
- **PlayStation `GNMF` & Console Texture Rules:**
  - Full **PlayStation `GNMF` archive** support for reading and packing PS5 archives.
  - Implements Bethesda's mip-area texture chunking and enforces **max texture chunks = `1` on Xbox `.ba2` archives**.
- **Validation & Hotfix 2 `assets.json` Fix:**
  - `BSArchPro.exe` (Hotfix 2) no longer writes trailing zero bytes into `assets.json` and safely reads existing `assets.json` files saved that way (eliminating startup failure).
  - Drops the obsolete `-sf1dds` help note claiming Starfield DDS archives require `-z`; stops forcing DDS texture compression (warns instead).
  - Refuses texture arrays, volume textures, and 1D textures when packing `.ba2` archives; refuses malformed archives and truncated LZ4 frames instead of crashing/hanging; leaves zero partial files behind on failed write/unpack.

---

## 6. Other Game Highlights (For Cross-Game Reference)

- **Skyrim SE / VR / Enderal SE:** Accepts and writes `INFO`, `DIAL`, `DLBR`, and `SCEN` overrides into `ONAM` on ESM-flagged plugins (matching `Update.esm` 1.7+; re-save older ESM-flagged plugins that override those records).
- **Fallout 76:** Updated to `HEDR 266` and Form Version `209`.
- **Morrowind (View-Only):** `NAME` links act like FormID links, `Referenced By` works, `INFO` keyed by topic + `INAM`, faction reactions shown, and `Check for Errors` enforces Morrowind identity/grid/leveled-list cycle rules.
- **Light Plugin DLL Detection:** Detects `OblivionESL.dll` on Oblivion and `Daytripper4.dll` capabilities on Fallout 4 VR.
