---
trigger: model_decision
description: "Apply whenever authoring, auditing, debugging, or deploying xSFEdit / xSF1Edit / xEdit Pascal (.pas) scripts, inspecting Starfield ESM subrecords in xEdit, or building isolated xEdit staging launchers."
---

# SF1Edit 4.1.5t Pascal Scripting & Plugin Hygiene Discipline

Before writing, editing, or reviewing any Starfield `.esm` patcher, `.pas` Edit Script, or isolated `xEdit` launcher, load `starfield-xedit-reference` (`SKILL.md`) and read `references/sf1edit_pascal_cookbook.md` for verified copy-pasteable idioms.

## Core Non-Negotiables

1. **`JvInterpreter` `4.1.5t` Safety:**
   - Never combine `Assigned(...)` with `and`/`or` (no boolean short-circuiting; always nest `if Assigned(x) then if ...`).
   - Never use function-style typecasts in expressions (`Cardinal(x)`, `TObject(x)`, `IInterface(x)`, `Pointer(x)`, `TForm(Sender)`). Sole `4.1.5t` exception: `Integer($80000000)` to convert an unsigned 32-bit hex literal (`$80000000..$FFFFFFFF`) into a signed `Integer`.
   - Pass only whole local variables to `var` parameters (`4.1.5t`), compare `DefType` via named `dt*` constants or `DefTypeAsText(...)`, keep calls `<= 33` arguments, and avoid `BoolToStr`, `IntToHex64` on 32-bit FormIDs, `FileFormIDtoLoadOrderFormID`, and `#$` hex character literals (use `#9`/`#10`/`#13` or `Chr()`).
   - In VCL dialogs, never touch `TListBox.Selected[i]` (use non-virtual `TListView` with `OwnerData := False`), never resize `TListColumn.Width` in `OnResize`, never reference `crHourGlass`/`crDefault`/`TScreen.WorkArea*`, and always initialize `InputQuery` `var` strings to `''` before calling.

2. **Starfield Record & Subrecord Guards:**
   - Validate all source files/records **before** calling `AddNewFileName(outName, True)` + `SetIsESM(patchFile, True)` (never zero-arg `AddNewFile`, never `.esp`, never `0x0200` Update flag on new records, never `0x0800` Blueprint masters).
   - Populate non-blank pure 7-bit ASCII `TES4.CNAM` (author handle, Creations handle preferred) and `TES4.SNAM` (`v<X.Y.Z> - <Brief plain-English description>`, `<= 200` chars) via `SetElementEditValues` / `Add(hdr, 'SNAM', True)`; never touch `HEDR`, raw `MAST`, or `XEKD`.
   - Enforce the 29 runtime-scriptable `VMAD` hosts and 68 bindable `ScriptPropertyObject` targets (`71` minus `NULL`/`PKIN`/`PLYR`, including `PGRE` in `4.1.5t`), handle `dfSorted` `VMAD \ Properties` by direct element handle (setting `propertyName`, `Type`, and `Flags='Edited'` before union values), resolve 8-child `OMOD` properties by field name + FourCC integer `SetNativeValue`, and descend `PERK` / `CTDA` (`Condition \ CTDA - CTDA \ Comparison Value`) wrappers to scalar leaves (`ElementCount = 0`).

3. **Pre-Flight Static Lint & Post-Mutation Assertions:**
   - Write pure 7-bit ASCII + Windows CRLF only, prefix custom `.pas` files and `unit` names with `_`, include `Version: X.Y.Z (YYYY-MM-DD)` in the top header comment, ensure zero duplicate `unit` names exist in `Edit Scripts\`, run `scripts/lint_xedit_pascal.py` before deployment, and assert read-back values + non-ITM status (`ConflictAllForElements`) + `Check(rec) = ''` before logging `STATUS: PASS`.
