# SF1Edit 4.1.5t Pascal (`JvInterpreter`) & Subrecord Cookbook

Complete implementation playbook and verified copy-paste idioms for authoring, auditing, and staging `xSFEdit.exe` / `xSF1Edit.exe` (**v4.1.5t**) Pascal (`.pas`) Edit Scripts on Starfield Creation Engine 2 plugins.

## 1. `JvInterpreter` Dialect Reference (`4.1.5s` & `4.1.5t`)

`JvInterpreter` executes Pascal using untyped `Variant` expressions and fixed dispatch tables. Standard Delphi shortcuts frequently compile nowhere and throw `[EJvInterpreterError]` or silent overflows at runtime:

| Forbidden / Fragile Pattern | Verified `4.1.5t` Pattern | Why It Breaks |
| :--- | :--- | :--- |
| `if Assigned(x) and Foo(x)` | `if Assigned(x) then if Foo(x) then ...` | `JvInterpreter` evaluates **both** sides of `and`/`or` without short-circuiting, crashing on `nil`. |
| `Cardinal(x)`, `TObject(x)`, `IInterface(x)`, `Pointer(x)`, `TForm(Sender)` | Pass `x` directly (`sl.AddObject(k, rec)` -> `ObjectToElement(sl.Objects[i])`); use `btn.Default := True` / `btn.Cancel := True` or unit `TForm` vars | Type names are not callable cast functions in expressions (`Undeclared Identifier`). Sole `4.1.5t` exception: `Integer($80000000)` on unsigned hex literals. |
| `$FFFFFFFF` assigned to `Integer` or `case` label | `Integer($FFFFFFFF)` (or `StrToInt64Def` wrap for `4.1.5s`+`4.1.5t`) | `4.1.5t` parses `$80000000..$FFFFFFFF` as unsigned `LongWord` (`4294967295`, not `-1`), overflowing signed `Integer`. |
| `FooVarParam(rec.Field)` / `FooVarParam(arr[i])` / `FooVarParam(s[i])` | Copy to a local variable `tmp`, call `FooVarParam(tmp)`, assign back | `4.1.5t` enforces `"Only a whole variable can be passed as a var parameter"` (`ieWholeVariableRequired`). |
| `DefType(el) = 7` (raw integer) | Named `dt*` constants or `DefTypeAsText(el) = 'dtArray'` | `4.1.5t` inserted `dtSubRecordRecursive` before `dtString`, shifting raw enum indices by `+1`. |
| `StrToInt('$FE000800')` | `v := StrToInt64Def('$' + hex, 0); if v > StrToInt64('2147483647') then v := v - StrToInt64('4294967296');` | Avoids signed 32-bit `EConvertError` / `EVariantOverflowError` (`#1235`) on Small (`FE`) and Medium (`FD`) FormIDs. |
| `IntToHex64(fid, 8)` on 32-bit FormIDs | `IntToHex(GetLoadOrderFormID(rec), 8)` | Negative signed-32 `$FE`/`$FD` values sign-extend to 16 hex digits (`FFFFFFFFFE000800`) in `IntToHex64`. |
| `fid := GetLoadOrderFormID(rec);` (signed `Integer` var) | `IntToHex(GetLoadOrderFormID(rec), 8)` inline without assigning to `Integer` | Small (`FE`) and Medium (`FD`) FormIDs exceed signed 32-bit `Integer` (`Type mismatch` / overflow in `4.1.5t`). |
| Unchecked `wbCopyElementToFile(rec, ...)` on records with `REFL` | Guard with `if Assigned(ElementBySignature(rec, 'REFL')) then` skip/log before copying | `4.1.5t` raises `Source contains Reflection and can not be copied` when target lacks Reflection support. |
| Treating any non-empty `Check(ov)` after editing as a script error | Capture pre-edit baseline `Check(src)` errors before `BeginUpdate` and fail only on newly introduced errors | Avoids false aborts on upstream `<Unknown: 118 $76>` `TERM` `CTDA` or `4.1.5t` `REFR` persist-loc warnings. |
| `#$FEFF` / hex char literals, `<<`, `>>`, `in [...]`, `with`, `BoolToStr` | Decimal `#9`/`#10`/`#13` or `Chr(b)`, `shl`/`shr`, `Pos('|'+s+'|', '|a|b|') > 0`, local `BoolStr` helper | Unsupported or broken tokens in `JvInterpreter`. |
| `InputQuery('Title', 'Prompt', prefilledStr)` where `prefilledStr <> ''` | Set `prefilledStr := '';` immediately before `InputQuery`, show default in prompt text, assign default if `Trim(prefilledStr) = ''` | `JvInterpreter` misreads pre-filled `var` strings in `InputQuery` as UTF-16LE, filling the dialog with garbled CJK characters. |
| Zero-arg `AddNewFile` | `AddNewFileName(outName, True)` + `SetIsESM(patchFile, True)` | Zero-arg `AddNewFile` creates an `.esp`, which Starfield cannot save as a Small/Medium master and Bethesda Creations rejects/corrupts on upload. |
| `TListBox.Selected[i]` / resizing `TListColumn.Width` in `OnResize` / `crHourGlass` / `TScreen.WorkAreaWidth` | Non-virtual `TListView` (`OwnerData := False`, `Items.Item[i].Selected`), one-time positive column width at creation, clear handlers before `Form.Free` | Unfixed `4.1.5t` VCL bugs (`Not enough parameters` on `Selected[i]`, nil-`FCollection` AV at RVA `0x3aee90` in `TListColumn.DoChange`, unregistered cursor/screen properties). |
| Multiple `.pas` files in `Edit Scripts\` sharing the same `unit` name (e.g. `_Foo.pas` and `_Foo_v2.pas`) | Delete or move `_v*.pas` staging backups outside `Edit Scripts\` | `JvInterpreter`'s unit scanner indexes duplicate `unit` declarations unpredictably, executing stale code or reporting bogus line-number errors. |

*(Note on `Format()`: `4.1.5t` fixed `OpenArrayFormat` for `%d`/`%u`/`%x`, full floats, and arrays up to `33` arguments; prefer `'0x' + IntToHex(fid, 8)` concatenation when scripts may also run on `4.1.5s`.)*

## 2. Fail-Fast Small Master (`.esm`) Patch Starter Template

Always validate every required source file and target record **before** calling `AddNewFileName` so a failed pre-check never leaves a dirty half-built plugin open in xEdit. Stamp `TES4.CNAM` and `TES4.SNAM`, verify non-ITM status via `ConflictAllForElements`, and run recursive `Check` before printing `STATUS: PASS`:

```pascal
{
  Version: 1.0.0 (2026-12-14)
  Author: <YourCreationsHandle>

  Template: Fail-fast Small Master (FE) Starfield .esm patch builder.
  Pure 7-bit ASCII + Windows CRLF only.
}
unit _Build_Example_Patch;

const
  SCRIPT_VERSION = '1.0.0';
  DEFAULT_AUTHOR = 'AuthorHandle';
  DEFAULT_OUT_ESM = 'MyMod_Patch.esm';
  SOURCE_MOD_ESM = 'TargetMod.esm';

var
  gRan: Boolean;

function FindFileByNameCI(aName: string): IInterface;
var
  i: Integer;
  f: IInterface;
begin
  Result := nil;
  for i := 0 to FileCount - 1 do begin
    f := FileByIndex(i);
    if Assigned(f) then begin
      if SameText(GetFileName(f), aName) then begin
        Result := f;
        Exit;
      end;
    end;
  end;
end;

function DescendToLeaf(aEl: IInterface): IInterface;
begin
  Result := aEl;
  while Assigned(Result) do begin
    if ElementCount(Result) = 0 then
      Exit;
    Result := ElementByIndex(Result, 0);
  end;
end;

procedure EnsureTransitiveMasters(aTargetFile, aRec: IInterface);
var
  srcFile, mFile: IInterface;
  i: Integer;
  srcName, mName, targetName: string;
begin
  if not Assigned(aTargetFile) then Exit;
  if not Assigned(aRec) then Exit;
  srcFile := GetFile(MasterOrSelf(aRec));
  if not Assigned(srcFile) then Exit;
  targetName := GetFileName(aTargetFile);
  srcName := GetFileName(srcFile);
  if SameText(srcName, targetName) then Exit;

  for i := 0 to MasterCount(srcFile) - 1 do begin
    mFile := MasterByIndex(srcFile, i);
    if Assigned(mFile) then begin
      mName := GetFileName(mFile);
      if not SameText(mName, targetName) then
        AddMasterIfMissing(aTargetFile, mName);
    end;
  end;
  AddMasterIfMissing(aTargetFile, srcName);
end;

function CollectCheckErrorsRecursive(aEl: IInterface; aErrors: TStringList): Integer;
var
  i: Integer;
  err: string;
  ch: IInterface;
begin
  Result := 0;
  if not Assigned(aEl) then Exit;
  err := Check(aEl);
  if err <> '' then begin
    aErrors.Add(Path(aEl) + ' -> ' + err);
    Result := Result + 1;
  end;
  for i := 0 to ElementCount(aEl) - 1 do begin
    ch := ElementByIndex(aEl, i);
    if Assigned(ch) then
      Result := Result + CollectCheckErrorsRecursive(ch, aErrors);
  end;
end;

procedure StampPluginHeader(aPatchFile: IInterface; const aAuthor, aSummary: string);
var
  hdr, snamEl: IInterface;
begin
  hdr := ElementByIndex(aPatchFile, 0);
  if not Assigned(hdr) then Exit;
  SetElementEditValues(hdr, 'CNAM', aAuthor);
  snamEl := ElementBySignature(hdr, 'SNAM');
  if not Assigned(snamEl) then
    snamEl := Add(hdr, 'SNAM', True);
  if Assigned(snamEl) then
    SetEditValue(snamEl, 'v' + SCRIPT_VERSION + ' - ' + aSummary);
end;

function Initialize: Integer;
begin
  gRan := False;
  Result := 0;
end;

function Process(e: IInterface): Integer;
begin
  Result := 0;
end;

function Finalize: Integer;
var
  srcFile, srcRec, patchFile, ovRec: IInterface;
  outName: string;
  errs: TStringList;
  i, errCount: Integer;
begin
  Result := 0;
  if gRan then Exit;
  gRan := True;

  srcFile := FindFileByNameCI(SOURCE_MOD_ESM);
  if not Assigned(srcFile) then begin
    AddMessage('[ERROR] Required master not loaded: ' + SOURCE_MOD_ESM);
    Result := 1;
    Exit;
  end;

  // 1. Resolve all required source records BEFORE prompting or creating the output plugin
  srcRec := MainRecordByEditorID(GroupBySignature(srcFile, 'WEAP'), 'TargetWeaponEDID');
  if not Assigned(srcRec) then begin
    AddMessage('[ERROR] Target record not found in ' + SOURCE_MOD_ESM);
    Result := 1;
    Exit;
  end;

  // 2. Empty-initialized InputQuery guard (prevents UTF-16LE CJK corruption)
  outName := '';
  if not InputQuery(
    'Build Small Master (.esm)',
    'Output .esm filename (leave blank for ' + DEFAULT_OUT_ESM + '):',
    outName
  ) then begin
    AddMessage('[CANCELLED] User cancelled prompt.');
    Exit;
  end;

  outName := Trim(outName);
  if outName = '' then
    outName := DEFAULT_OUT_ESM;
  if not SameText(ExtractFileExt(outName), '.esm') then
    outName := ChangeFileExt(outName, '.esm');

  if Assigned(FindFileByNameCI(outName)) then begin
    AddMessage('[ERROR] Output file already loaded: ' + outName);
    Result := 1;
    Exit;
  end;

  // 3. Create Small Master (FE, 0x0100) .esm and stamp TES4.CNAM + TES4.SNAM
  patchFile := AddNewFileName(outName, True);
  if not Assigned(patchFile) then begin
    AddMessage('[ERROR] AddNewFileName failed for ' + outName);
    Result := 1;
    Exit;
  end;
  SetIsESM(patchFile, True);
  StampPluginHeader(patchFile, DEFAULT_AUTHOR, 'Compatibility patch for ' + SOURCE_MOD_ESM + '.');

  EnsureTransitiveMasters(patchFile, srcRec);
  ovRec := wbCopyElementToFile(srcRec, patchFile, False, True);
  if not Assigned(ovRec) then begin
    AddMessage('[ERROR] wbCopyElementToFile failed.');
    Result := 1;
    Exit;
  end;
  if not Equals(GetFile(ovRec), patchFile) then begin
    AddMessage('[ERROR] Override ownership verification failed.');
    Result := 1;
    Exit;
  end;

  // 4. Apply mutations here, then verify non-ITM and 0 Check for Errors issues
  // ...

  if ConflictAllForElements(srcRec, ovRec, False, False) <= caNoConflict then begin
    AddMessage('[ERROR] Override matches master (unintentional ITM) - mutation did not stick!');
    Result := 1;
    Exit;
  end;

  errs := TStringList.Create;
  try
    errCount := CollectCheckErrorsRecursive(ovRec, errs);
    if errCount > 0 then begin
      for i := 0 to errs.Count - 1 do
        AddMessage('  [CHECK-ERR] ' + errs[i]);
      AddMessage('[ERROR] Check for Errors found ' + IntToStr(errCount) + ' issue(s).');
      Result := 1;
      Exit;
    end;
  finally
    errs.Free;
  end;

  AddMessage('STATUS: PASS - ' + GetFileName(patchFile) + ' verified clean (0 errors, non-ITM). Save with Ctrl+S.');
end;

end.
```

## 3. Safe FormID Resolution & Signed-32 `$FE` / `$FD` Helpers

- `RecordByFormID(aFile, fileFormID, allowInjected)` expects a **file-relative** `FixedFormID`, not a load-order FormID. Convert load-order FormIDs via `LoadOrderFormIDtoFileFormID` + signed-32 wrap, or use `RecordFromFileByFormID(aFile, '00123456')` (`4.1.5n`+) / `MainRecordByEditorID(GroupBySignature(aFile, aSig), aEdid)`.
- `GetLoadOrder(aFile)` returns the module list index, **not** the FormID high byte when Small (`FE`) or Medium (`FD`) plugins precede full masters. Detect a plugin's masked FormID prefix (`$FFFFF000` `FE`, `$FFFF0000` `FD`, `$FF000000` Full) from a local record (`Equals(GetFile(MasterOrSelf(rec)), aFile)`).

```pascal
function WrapSigned32(aVal: Int64): Integer;
begin
  if aVal > StrToInt64('2147483647') then
    Result := aVal - StrToInt64('4294967296')
  else
    Result := aVal;
end;

function HexToSigned32(const aHex8: string): Integer;
begin
  Result := WrapSigned32(StrToInt64Def('$' + aHex8, 0));
end;

function ResolveRecordInFileByLoadOrderHex(aFile: IInterface; const aLoHex8: string): IInterface;
var
  loId, fileId: Integer;
begin
  Result := nil;
  if not Assigned(aFile) then Exit;
  loId := HexToSigned32(aLoHex8);
  fileId := WrapSigned32(LoadOrderFormIDtoFileFormID(aFile, loId));
  Result := RecordByFormID(aFile, fileId, False);
  if not Assigned(Result) then
    Result := RecordByFormID(aFile, fileId, True);
end;
```

## 4. Verified Starfield Subrecord Recipes

### A. `CTDA` Conditions (`Condition \ CTDA - CTDA \ Comparison Value`)
- **Wrapper Name Trap (`4.1.5t` Live-Verified):** In `xSF1Edit 4.1.5t`, each `Condition` struct reports `Signature(condEl) = 'CTDA'` (its first member's signature) with `< 3` children, and its inner `CTDA` subrecord displays `Name(el) = 'CTDA - CTDA'` (or `'CTDA'`, **never** `'CTDA - Condition Data'`). Full path example: `SCEN \ Phases \ Phase \ Start Conditions \ Conditions \ Condition \ CTDA - CTDA \ Comparison Value`.
- **Safe Mutation:** Recurse through containers until `Pos('Comparison Value', Name(el)) > 0` (or when appending a new condition: `ctda := ElementAssign(conds, HighInteger, nil, False); if Assigned(ElementByPath(ctda, 'CTDA')) then ctda := ElementByPath(ctda, 'CTDA');`), then descend via `DescendToLeaf` (`ElementCount = 0`) before calling `SetEditValue(leaf, '2.000000')` or `SetNativeValue(leaf, 2.0)`.

### B. `OMOD \ DATA \ Properties[i]` (8-Child Layout & FourCC Integers)
- Each 24-byte Starfield `DATA\Properties[i]` entry has **8** children:
  - `[0]` `Value Type` (1B) — **MUST be set first** (switches union schema of `Value 1` and `Value 2`)
  - `[1]` `Unused` (3B byte array — reading `ElementByIndex(prop, 1..5)` throws `Type mismatch`)
  - `[2]` `Function Type` (1B)
  - `[3]` `Unused` (3B byte array)
  - `[4]` `Value` (4B FourCC integer; write via `SetNativeValue`, **never** `SetEditValue(el, 'WKEY')` which throws `EConvertError`: `WKEY` = `$59454B57`, `AKEY` = `$59454B41`, `WDTV` = `$56544457`)
  - `[5]` `Value 1` / `Value 1 - *`
  - `[6]` `Value 2` / `Value 2 - *`
  - `[7]` `Step`
- Preserve engine-reserved vanilla ActorValue/enum IDs `< $00000800` (such as `$00000310` on Armor `AACT` properties where `LinksTo` is `nil`) via `SetNativeValue`.

### C. `PERK` (`Ranks \ Rank \ Effects \ Effect` & `PRKE` Struct Signature Trap)
- Starfield `PERK` nests effects at `Ranks \ Rank \ Effects \ Effect` (not top-level `Effects`) and nests `EPFT`, `EPFB`, and `EPFD` under `Function Parameters`.
- Because `Effect` is a multi-subrecord struct whose first member is `PRKE`, `Signature(effectEl)` returns `'PRKE'`. Query `ElementByPath(effectEl, 'PRKE\Priority')` or search strict descendants only, and always run `DescendToLeaf` before `SetNativeValue`.
- In `4.1.5t`, virtual Perk Activity Tree edits (e.g., `Repetitions`) properly serialize back into `ATAV` `Configuration` JSON.

### D. `VMAD` Script & Property Attachment (`dfSorted` + 29 Runtime Hosts + 68 Bindable Targets)
- **Validate Host & Target Signatures First:** Only **29** main-record signatures execute `VMAD` scripts at runtime (`ACHR, ACTI, ALCH, AMMO, ARMO, BOOK, CONT, DOOR, FLOR, FURN, GBFM, INFO, KEYM, LIGH, MGEF, MISC, MSTT, NPC_, PACK, PERK, PGRE, PHZD, QUST, REFR, SCEN, TACT, TERM, TMLM, WEAP`; `TERM` takes `ObjectReference`, `TMLM` takes `TerminalMenu`). Only **68** signatures are bindable `ScriptPropertyObject` targets (`71` allowed in `4.1.5t` including `PGRE`, minus `NULL`, `PKIN`, `PLYR`; `COBJ` is forbidden).
- **Sort-Safe Handle-Direct Population (`wbVMADProperties` is `dfSorted`):** Writing `propertyName` immediately re-sorts `Properties` case-insensitively. Never pre-allocate `N` slots and loop by `ElementByIndex(propsEl, i)`.
  - **From-Scratch Creation (`Add(rec, 'VMAD', True)`):** Set `VMAD` `version = 6`, `objectFormat = 2`. When `Add(scriptEntry, 'Properties', True)` runs, xEdit creates an unnamed placeholder at slot `[0]`. Reuse `ElementByIndex(propsEl, 0)` for `i = 0` (or remove slot `[0]` if `0` properties are needed), and call `propEntry := ElementAssign(propsEl, HighInteger, nil, False)` for `i = 1..N-1`. On each `propEntry` handle, **always write in this exact order** inside `BeginUpdate(rec)` / `EndUpdate(rec)`:
    1. `propertyName`
    2. `Type` (`'Object'`, `'Int32'`, `'Float'`, `'Bool'`, `'String'`, `'Array of Object'`, etc.)
    3. `Flags` (`'Edited'`)
    4. `Value` union (`Add(propEntry, 'Value', True)` -> for `'Object'`, set `Value\Object Union\Object v2\Alias` to `'None'` and `Value\Object Union\Object v2\FormID` to 8-hex load-order FormID, ensuring transitive masters exist on the target file first).
  - **Template-Clone Pattern (`NH_Display_Media` `0x00002872`):** Overwrite slot `[0]` (`MessageToShow`) on `i = 0` first so `MessageToShow` is gone before appending `1..N-1` via `propEntry := ElementAssign(propsEl, HighInteger, srcFirstProp, False)`. Always run a post-write read-back loop asserting exact `ElementCount(propsEl)` and `GetLoadOrderFormID(MasterOrSelf(LinksTo(formIdEl)))`.

### E. `APPR` / `KWDA` / `FLST` / `GMST` / `INNR` / `SCEN`
- **`APPR` / `KWDA` / `FLST`:** Deduplicate by `GetLoadOrderFormID(MasterOrSelf(LinksTo(el)))`, add `GetFile(MasterOrSelf(targetRec))` + transitive masters first, append valid entries via `ElementAssign(arr, HighInteger, nil, False)`, **then** prune placeholder `[0] NULL [00000000]` entries backwards (`downto 0`) via `RemoveByIndex(arr, k, True)` (`4.1.5s` `5830179`), and sync `KSIZ` if present.
- **`GMST` (Integer):** `SetNativeValue(ElementByIndex(ElementByPath(rec, 'DATA'), 0), 120);` (never on the `DATA` union container).
- **`INNR`:** After cloning/editing a rule in `Naming Rule Sets \ [i] \ Naming Rules`, sync `SetNativeValue(ElementByPath(ruleSetEl, 'VNAM'), ElementCount(rulesEl))`.
- **`SCEN` / `DIAL` Overrides:** `wbCopyElementToFile` automatically copies the parent `QUST` header into the patch plugin (required by Creation Engine 2 before a `GRUP Quest Children` block) and registers `SCEN`/`DIAL` in `TES4.ONAM`. Never call `RemoveNode` on a parent `QUST` where `ElementCount(ChildGroup(qust)) <> 0`.

## 5. Crash-Proof High-DPI VCL Multi-Select Dialog Boilerplate (`4.1.5t`)

Avoids `TCustomListBox.Selected[i]` (`Not enough parameters`), `TListColumn.DoChange` nil-`FCollection` AV (RVA `0x3aee90`), `TForm(Sender)` expression casts, and unregistered `crHourGlass` / `TScreen.WorkArea*`:

```pascal
var
  gDlgForm: TForm;
  gLvItems: TListView;

procedure ClearDialogEvents;
begin
  if Assigned(gLvItems) then begin
    gLvItems.OnClick := nil;
    gLvItems.OnDblClick := nil;
    gLvItems.OnKeyUp := nil;
  end;
end;

function ShowMultiSelectDialog(aItems, aSelectedOut: TStringList): Boolean;
var
  col: TListColumn;
  li: TListItem;
  btnOk, btnCancel: TButton;
  i: Integer;
begin
  Result := False;
  gDlgForm := TForm.Create(nil);
  try
    gDlgForm.Caption := 'Select Items';
    gDlgForm.Width := gDlgForm.ScaleValue(560);
    gDlgForm.Height := gDlgForm.ScaleValue(420);
    gDlgForm.Position := poMainFormCenter;
    gDlgForm.BorderStyle := bsDialog;

    gLvItems := TListView.Create(gDlgForm);
    gLvItems.Parent := gDlgForm;
    gLvItems.Left := gDlgForm.ScaleValue(12);
    gLvItems.Top := gDlgForm.ScaleValue(12);
    gLvItems.Width := gDlgForm.ClientWidth - gDlgForm.ScaleValue(24);
    gLvItems.Height := gDlgForm.ClientHeight - gDlgForm.ScaleValue(60);
    gLvItems.ViewStyle := vsReport;
    gLvItems.ReadOnly := True;
    gLvItems.RowSelect := True;
    gLvItems.MultiSelect := True;
    gLvItems.HideSelection := False;
    gLvItems.OwnerData := False; // Mandatory: non-virtual list
    gLvItems.ShowColumnHeaders := False;

    col := gLvItems.Columns.Add;
    col.Caption := 'Item';
    col.Width := gLvItems.Width - gDlgForm.ScaleValue(28); // Set once; never resize in OnResize

    for i := 0 to aItems.Count - 1 do begin
      li := gLvItems.Items.Add;
      li.Caption := aItems[i];
    end;

    btnOk := TButton.Create(gDlgForm);
    btnOk.Parent := gDlgForm;
    btnOk.Caption := 'OK';
    btnOk.ModalResult := mrOk;
    btnOk.Default := True; // Handles Enter without OnKeyDown / TForm(Sender) cast
    btnOk.Width := gDlgForm.ScaleValue(84);
    btnOk.Height := gDlgForm.ScaleValue(26);
    btnOk.Left := gDlgForm.ClientWidth - gDlgForm.ScaleValue(184);
    btnOk.Top := gDlgForm.ClientHeight - gDlgForm.ScaleValue(38);

    btnCancel := TButton.Create(gDlgForm);
    btnCancel.Parent := gDlgForm;
    btnCancel.Caption := 'Cancel';
    btnCancel.ModalResult := mrCancel;
    btnCancel.Cancel := True; // Handles Esc without OnKeyDown / TForm(Sender) cast
    btnCancel.Width := gDlgForm.ScaleValue(84);
    btnCancel.Height := gDlgForm.ScaleValue(26);
    btnCancel.Left := btnOk.Left + btnOk.Width + gDlgForm.ScaleValue(8);
    btnCancel.Top := btnOk.Top;

    if gDlgForm.ShowModal = mrOk then begin
      for i := 0 to gLvItems.Items.Count - 1 do begin
        if gLvItems.Items.Item[i].Selected then
          aSelectedOut.Add(aItems[i]);
      end;
      Result := True;
    end;
  finally
    ClearDialogEvents;
    gLvItems := nil;
    gDlgForm.Free;
    gDlgForm := nil;
  end;
end;
```

## 6. Schema Inspection & Isolated PowerShell 7 Staging

- **Never Guess Unknown Subrecord Paths:** When modifying an unfamiliar Starfield record type, inspect `Core/wbDefinitionsSF1.pas` or export a sample record first using `_Export_Record_To_JSON.pas` (with `IncludeTypeMeta = True`) so exact runtime `Name(el)`, `Signature(el)`, and `DefTypeAsText(el)` labels are verified before coding.
- **Fast Isolated Launch Flags:** Pass `-nobuildrefs -quickedit:<Plugin.esm>` to `xSF1Edit.exe` (never a bare positional plugin filename, and never `-l:` for log paths — `-l:` sets localization language while logs append to `SF1Edit_log.txt` next to the executable).
- **Isolated `-P:` Staging & Wwise BA2 Hardlinks:** When staging an isolated plugins list via `-P:"<dir>\plugins.txt"`, copy `%LOCALAPPDATA%\Starfield\Plugins.sf1viewsettings` to `<dir>\plugins.sf1viewsettings` with updated `[DeveloperMessage] LastShownOn` (`([datetime]::Today - [datetime]'1899-12-30').TotalDays`) and hardlink official Bethesda `- Localization.ba2`, `Starfield - WwiseSounds*.ba2`, and `Starfield - Voices*.ba2` archives so Wwise GUID checks report `0` false warnings.
- **`PapyrusCompiler.exe` (`4.7.0.5`) CWD Isolation:** Always `Push-Location` into a flat `$env:TEMP` scratch directory before invoking `PapyrusCompiler.exe` (it implicitly scans `$PWD` recursively and aborts on `>260`-character paths).
