---
name: sf1edit-pascal-scripting
description: >-
  Author, audit, debug, and deploy xSF1Edit 4.1.5t Pascal (.pas) automation
  scripts and isolated PowerShell 7 (pwsh) staging launchers for Starfield
  ESM plugins. Use when writing or fixing xEdit scripts, handling Starfield
  1.16.x subrecords (OMOD, GMST, INNR, COBJ, APPR, KWDA, PERK, QUST VMAD),
  preventing master leakage from read-only reference plugins, preserving user
  xEdit .sf1viewsettings, or staging isolated Starfield Data views.
---

# SF1Edit 4.1.5t Pascal Scripting & Isolated Staging

Write and audit JvInterpreter-safe xEdit Pascal (`.pas`) automation scripts and isolated PowerShell 7 staging launchers for Starfield Creation Engine 2 plugins without corrupting FormIDs, leaking masters, or clobbering user UI settings.

## Workstation Layout Conventions

- **Executable:** `<xEditDir>\xSF1Edit.exe` (xEdit `4.1.5t` x64, renamed from archive `xSFEdit.exe` so Starfield mode auto-loads without a game-selection popup; avoid legacy `SF1Edit64.exe` / `xSF1Edit64.exe` from older releases).
- **Edit Scripts:** `<xEditDir>\Edit Scripts\` (ground-truth reference for valid `xEditAPI` functions in your installed build).
- **Append-Only Log:** `<xEditDir>\SF1Edit_log.txt` (note: `-l:` sets language, not log file path).
- **User UI Settings:** `%LOCALAPPDATA%\Starfield\Plugins.sf1viewsettings`
- **Live Starfield Data (Read-Only Source):** `<StarfieldDataDir>` (for example, `<SteamLibrary>\steamapps\common\Starfield\Data\`).

## 1. JvInterpreter Dialect Reference (4.1.5t)

JvInterpreter parses Pascal with untyped `Variant` expressions. Standard Delphi constructs frequently fail at runtime with `[EJvInterpreterError] Undeclared Identifier`:

| Avoid (Runtime Crash / Bug) | Use Instead (Verified in 4.1.5t) |
| :--- | :--- |
| `if Assigned(x) and Foo(x)` | `if Assigned(x) then if Foo(x) then ...` (`JvInterpreter` evaluates **both** sides of `and`/`or` without short-circuiting) |
| `StrToInt('$FE000800')` | `v := StrToInt64Def('$' + hex, 0); if v > 2147483647 then v := v - 4294967296;` (avoids `#1235` signed 32-bit overflow) |
| `AddRequiredElementMasters(LinksTo(el), gTargetFile, False)` alone | Also add `GetFile(MasterOrSelf(lnk))` + transitive `MAST` up-chain before `ElementAssign`, assert `Equals(GetFile(ov), gTargetFile)`, and guard any later-loading protected overhaul winners |
| `Cardinal(x)`, `IInterface(x)`, `TObject(x)`, object/interface `Integer(x)` | Pass `x` directly (JvInterpreter coerces Variants); retrieve stored interfaces via `ObjectToElement(sl.Objects[i])` (`Integer($80000000)` is valid only for `4.1.5t` signed hex-literal conversion) |
| `sl.AddObject(key, TObject(rec))` | `sl.AddObject(key, rec)` |
| `Format('0x%.8x %s', [fid, s])` | `'0x' + IntToHex(fid, 8) + ' ' + s` |
| `array of string` / open-array `[a, b]` | `TStringList` or `TList` (always `.Free` in `Finalize`) |
| `BoolToStr(b, True)` | Local helper `function MyBoolStr(b: Boolean): string; begin if b then Result := 'True' else Result := 'False'; end;` |
| `RecordByFormID(targetFile, loadOrderFID, True)` | Scan `GroupBySignature` or pre-indexed `TStringList` keyed by 6-hex local ID (see Section 2) |
| `FileFormIDtoLoadOrderFormID(f, fid)` | Avoid (unreliable on Medium `0xFD` / Light `0xFE` masters) |
| `SetEditValue(propValEl, 'WKEY')` | `SetNativeValue(propValEl, $59454B57)` (little-endian FourCC uint32) |
| `hi = GetLoadOrder(aFile)` | Detect masked FormID prefix from a sample local record (`$FFFFF000` `FE` / `$FFFF0000` `FD` / `$FF000000` Full) |
| `ElementByName(perkRec, 'Effects')` / `Signature(effectEl) = 'PRKE'` | `Ranks\Rank\Effects\Effect`; `ElementByPath(eff, 'PRKE\Priority')` + strict-descendant leaf search for `Function Parameters\EPFB` & `EPFD` |
| `ElementByIndex(prop, 1..5)` on `OMOD DATA\Properties[i]` | Resolve by name/prefix (`FindPropField`) because Starfield properties have 8 children (`Unused` 3B byte arrays at indices `1` and `3`) |
| Raw `DefType` integer checks for `dtString`+ (`4.1.5t` shift) | Use named `DefType` constants (`dtSubRecordRecursive` inserted before `dtString` shifted raw integers by `+1`) |
| Uncast `$80000000`–`$FFFFFFFF` hex literals in signed `Integer` / `case` | Wrap in `Integer($80000000)` (`4.1.5t` parses `$80000000`–`$FFFFFFFF` as unsigned `DWord`; `$FFFFFFFF` = `4294967295`, no longer `-1`) |
| Passing `r.field`, `arr[i]`, `s[i]`, or expressions to `var` params | Pass a whole local variable (`4.1.5t` enforces strict whole-variable `var` parameters) |
| `RemoveNode` / script writes on `TES4`, read-only, or `Compare To` files | Guard against non-editable targets (`4.1.5t` `RemoveNode` refuses `TES4`/read-only/unremovable nodes; scripts cannot write `Compare To` files) |

Always guard `Process(e)` against `TES4` and `PLYR`:

```pascal
if (Signature(e) = 'TES4') or (Signature(e) = 'PLYR') then Exit;
```

## 2. Safe FormID Resolution & Link Helpers

`RecordByFormID(aeFile, aiFormID, abAllowInjected)` expects a **file-relative** `FixedFormID`, not a load-order FormID. For `Starfield.esm` (`slot 00`), `RecordByFormID(sfFile, fid and $00FFFFFF, True)` works only because slot `00` file-relative equals load-order. For any non-slot-`00` plugin (full, medium `0xFD`, or light `0xFE`), match local records by `Equals(GetFile(MasterOrSelf(rec)), aFile)` and low 24-bit short ID (`$00FFFFFF` mask for full plugins; or full `FixedFormID` match when needed):

```pascal
function BuildLocalIndex(aFile: IInterface; aSig: string): TStringList;
var
  grp, rec: IInterface;
  i, shortId: Integer;
begin
  Result := TStringList.Create;
  Result.Sorted := True;
  Result.Duplicates := dupIgnore;
  grp := GroupBySignature(aFile, aSig);
  if not Assigned(grp) then Exit;
  for i := 0 to ElementCount(grp) - 1 do begin
    rec := ElementByIndex(grp, i);
    if Equals(GetFile(MasterOrSelf(rec)), aFile) then begin
      shortId := GetLoadOrderFormID(rec) and $00FFFFFF;
      Result.AddObject(IntToHex(shortId, 6), rec);
    end;
  end;
end;

function LookupIndexed(sl: TStringList; shortId: Integer): IInterface;
var
  idx: Integer;
begin
  Result := nil;
  if sl.Find(IntToHex(shortId and $00FFFFFF, 6), idx) then
    Result := ObjectToElement(sl.Objects[idx]);
end;

procedure SetLinkRec(el, targetRec: IInterface);
begin
  SetEditValue(el, IntToHex(GetLoadOrderFormID(targetRec), 8));
end;
```

Small (`0x100` / `FE`) and Medium (`0x400` / `FD`) plugins shift `GetLoadOrder(aFile)` file-list indices away from full-master FormID prefixes (for example, `fileIndex=11` when FormIDs start with `$04`). Always detect each file's true FormID prefix from a sample local record:

```pascal
function DetectFileSampleLocalFID(aFile: IInterface): Cardinal;
var
  i, j: Integer;
  grp, rec: IInterface;
begin
  Result := 0;
  if not Assigned(aFile) then Exit;
  for i := 0 to ElementCount(aFile) - 1 do begin
    grp := ElementByIndex(aFile, i);
    if Signature(grp) = 'TES4' then Continue;
    for j := 0 to ElementCount(grp) - 1 do begin
      rec := ElementByIndex(grp, j);
      if Signature(rec) = 'GRUP' then Continue;
      if Equals(GetFile(MasterOrSelf(rec)), aFile) then begin
        Result := GetLoadOrderFormID(rec);
        if Result <> 0 then Exit;
      end;
    end;
  end;
end;

function PrefixMaskForFID(aSampleFID: Cardinal): Cardinal;
var
  hi: Integer;
begin
  Result := 0;
  if aSampleFID = 0 then Exit;
  hi := (aSampleFID shr 24) and $FF;
  if hi = $FE then
    Result := $FFFFF000
  else if hi = $FD then
    Result := $FFFF0000
  else
    Result := $FF000000;
end;
```

## 3. Verified Starfield 1.16.x Subrecord Idioms

### `OMOD` (`DATA\Name` and `DATA\Properties`)
- Target class element: `DATA\Name` (`'TESObjectWEAP_InstanceData'`, `'TESObjectARMOR_InstanceData'`).
- Actual 8-child layout inside each 24-byte Starfield `DATA\Properties[i]` entry (**do not use raw indices `1..5`**):
  - `0`: `Value Type` (1B) - **must be set first** when creating or editing a property because it changes the union schema of `Value 1` and `Value 2`.
  - `1`: `Unused` (3B `wbByteArray`)
  - `2`: `Function Type` (1B)
  - `3`: `Unused` (3B `wbByteArray` - calling `GetNativeValue` here returns a byte-array Variant and causes `Type mismatch`)
  - `4`: `Value` (4B FourCC property enum, **integer-backed**; use `SetNativeValue`, never `SetEditValue`):
    - `WKEY` (`Weapon - Keyword`) = `$59454B57` (`1497713495`)
    - `AKEY` (`Armor - Keyword`) = `$59454B41` (`1497713473`)
    - `WDTV` (`Weapon - DamageTypeValues`) = `$56544457` (`1448363095`)
    - General little-endian formula for 4 ASCII bytes `c0 c1 c2 c3`: `(ord(c3) shl 24) or (ord(c2) shl 16) or (ord(c1) shl 8) or ord(c0)`.
  - `5`: `Value 1` / `Value 1 - *` (`Int`, `Float`, `Bool`, `FormID`, `Enum`, etc.)
  - `6`: `Value 2` / `Value 2 - *`
  - `7`: `Step`
- Resolve `DATA\Properties[i]` subfields by name/prefix rather than raw index:

```pascal
function FindPropField(aProp: IInterface; const aExact1, aExact2, aPrefix: string): IInterface;
var
  i: Integer;
  el: IInterface;
  nm: string;
begin
  Result := nil;
  if not Assigned(aProp) then Exit;
  if aExact1 <> '' then begin
    Result := ElementByName(aProp, aExact1);
    if Assigned(Result) then Exit;
  end;
  if aExact2 <> '' then begin
    Result := ElementByName(aProp, aExact2);
    if Assigned(Result) then Exit;
  end;
  if aPrefix <> '' then begin
    for i := 0 to ElementCount(aProp) - 1 do begin
      el := ElementByIndex(aProp, i);
      nm := Name(el);
      if Copy(nm, 1, Length(aPrefix)) = aPrefix then begin
        Result := el;
        Exit;
      end;
    end;
  end;
end;
```

- **Engine-reserved vanilla IDs (`< $00000800`):** Vanilla ActorValue/enum FormIDs such as `$00000310` on Armor `AACT` properties are engine-internal rather than ESM records, so `LinksTo(v1Src)` returns `nil`. Preserve native integers `< $00000800` via `SetNativeValue` while still aborting on unresolved FormIDs `< 0` or `>= $00000800`.

### `GMST` (Integer Game Settings)
```pascal
SetNativeValue(ElementByIndex(ElementByPath(rec, 'DATA'), 0), 120);
```

### `INNR` (Instance Naming Rules)
- Navigate `Naming Rule Sets` -> set `i` -> `Naming Rules`.
- Clone a same-file sibling rule that already has `KWDA`, update `WNAM` and `KWDA`, and **always sync the sibling `VNAM` count**:
```pascal
SetNativeValue(ElementByPath(ruleSetEl, 'VNAM'), ElementCount(rulesEl));
```

### `APPR` / `KWDA` (`4.1.5s` Post-Append Backwards `NULL` Pruning & `KSIZ` Sync)
Deduplicate by `GetLoadOrderFormID(MasterOrSelf(LinksTo(el)))` (never raw `GetEditValue` strings), add `GetFile(MasterOrSelf(targetRec))` + transitive masters first, append valid entries via `ElementAssign(arr, HighInteger, nil, False)`, and **then** prune any placeholder `00000000` (`NULL`) slots backwards before syncing `KSIZ`:
```pascal
slot := ElementAssign(arr, HighInteger, nil, False);
SetLinkRec(slot, targetRec);
for k := ElementCount(arr) - 1 downto 0 do begin
  entryEl := ElementByIndex(arr, k);
  if not Assigned(LinksTo(entryEl)) then
    RemoveByIndex(arr, k, True);
end;
if Assigned(ElementByPath(rec, 'KSIZ')) then
  SetNativeValue(ElementByPath(rec, 'KSIZ'), ElementCount(arr));
```

### `COBJ` (`FVPA` Components)
Starfield `FVPA` component entries are 12 bytes (`Component`, `Count`, `Curve`), not 8 bytes; guard `ElementCount(compEl) >= 2` when reading or rewriting components.

### `QUST VMAD` (Alias / Quest Scripts)
Do not hardcode a single fixed path depth inside `VMAD`. Walk child elements recursively looking for `'Alias Scripts'` / `'Scripts'` containers and match child `'ScriptName'` values before calling `Remove(scriptEl)`.

### `PERK` (`Ranks\Rank\Effects` & `Function Parameters`)
- Starfield `PERK` nests effects under `Ranks \ Rank \ Effects \ Effect` rather than top-level `Effects`, and places `EPFT`, `EPFB` (`Perk Entry ID (unique)`), and `EPFD` (`Float`) inside `Function Parameters`.
- **Multi-subrecord `Signature()` trap:** In xEdit, a struct container such as `Effect` reports `Signature(newEff) = 'PRKE'` (its first member's signature). A naive recursive check `if SameText(Signature(aEl), aSig)` on `newEff` returns `newEff` itself rather than `[0] PRKE`, causing `ElementByIndex(..., 2)` fallbacks to hit `Perk Conditions` (`Does not support editing`).
- Always use explicit paths like `ElementByPath(newEff, 'PRKE\Priority')` or search strict descendants only, and descend to a scalar leaf before writing:

```pascal
function FindDescendantBySignature(aParent: IInterface; const aSig: string): IInterface;
var
  i: Integer;
  child, sub: IInterface;
begin
  Result := nil;
  if not Assigned(aParent) then Exit;
  for i := 0 to ElementCount(aParent) - 1 do begin
    child := ElementByIndex(aParent, i);
    if SameText(Signature(child), aSig) then begin
      Result := child;
      Exit;
    end;
    sub := FindDescendantBySignature(child, aSig);
    if Assigned(sub) then begin
      Result := sub;
      Exit;
    end;
  end;
end;

function FindDescendantLeafBySignature(aParent: IInterface; const aSig: string): IInterface;
begin
  Result := FindDescendantBySignature(aParent, aSig);
  while Assigned(Result) do begin
    if ElementCount(Result) = 0 then Break;
    Result := ElementByIndex(Result, 0);
  end;
end;
```

### Zero Master Leakage (Cloning from Read-Only Reference Plugins)
- Never call `wbCopyElementToFile(refRec, targetFile, ...)` or `wbCopyElementToRecord` when `refRec` lives in a read-only reference plugin (for example, `<ReferenceOverhaul>.esm`) and contains reference-local FormIDs; xEdit will auto-add the reference plugin as a master.
- Instead, clone an existing same-file template (`wbCopyElementToFile(localTpl, targetFile, True, True)`), copy scalar values from `refRec`, remap every FormID reference to target-local or shared-master records, and assert `MasterCount(targetFile)` + exact master filenames in `Finalize`.

## 4. Isolated PowerShell 7 (pwsh) Staging & View Settings

### Preserve User UI Settings & Suppress Developer Splash
Whenever a launcher passes `-P:"<dir>\<name>.txt"` to `xSF1Edit.exe`, xEdit looks for `<dir>\<name>.sf1viewsettings`. Seed it from `%LOCALAPPDATA%\Starfield\Plugins.sf1viewsettings` and refresh `[DeveloperMessage]` `LastShownOn`:

```powershell
function Sync-XEditViewSettings {
    param([Parameter(Mandatory = $true)][string]$TargetPluginsTxt)
    $userSettings = Join-Path $env:LOCALAPPDATA 'Starfield\Plugins.sf1viewsettings'
    if (-not (Test-Path -LiteralPath $userSettings)) { return }
    $targetSettings = [System.IO.Path]::ChangeExtension($TargetPluginsTxt, '.sf1viewsettings')
    $delphiDays = [int]([datetime]::Today - [datetime]'1899-12-30').TotalDays
    $lines = [System.IO.File]::ReadAllLines($userSettings)
    $out = New-Object System.Collections.Generic.List[string]
    $inDevMsg = $false
    $sawDevMsgSection = $false
    $updatedLastShown = $false
    foreach ($line in $lines) {
        if ($line -match '^\[(.+)\]$') {
            if ($inDevMsg -and (-not $updatedLastShown)) {
                $out.Add("LastShownOn=$delphiDays")
                $updatedLastShown = $true
            }
            $inDevMsg = ($Matches[1] -eq 'DeveloperMessage')
            if ($inDevMsg) { $sawDevMsgSection = $true }
            $out.Add($line)
            continue
        }
        if ($inDevMsg -and ($line -match '^LastShownOn=')) {
            $out.Add("LastShownOn=$delphiDays")
            $updatedLastShown = $true
        } else {
            $out.Add($line)
        }
    }
    if (-not $updatedLastShown) {
        if (-not $sawDevMsgSection) {
            $out.Add('')
            $out.Add('[DeveloperMessage]')
        }
        $out.Add("LastShownOn=$delphiDays")
    }
    [System.IO.File]::WriteAllLines($targetSettings, $out)
}
```

### Hardlink Official Bethesda BA2s (Clean `Check for Errors`)
Hardlink read-only from `<StarfieldDataDir>` into `staged_data\` so Wwise GUID checks report `0` false warnings:
- `*- Localization.ba2`, `Starfield - Interface.ba2`, `Starfield - Misc.ba2`, `Starfield - WwiseSounds*.ba2`, `Starfield - Voices*.ba2`
- `ShatteredSpace - Main.ba2`, `ShatteredSpace - Voices_en.ba2`
- `SFBGS003`, `SFBGS004`, `SFBGS006`, `SFBGS007`, `SFBGS008`, `SFBGS00D`, `SFBGS047`, `SFBGS050` (` - Main.ba2` and ` - Voices_en.ba2`)

### Launcher & Log-Slicing Rules
- Stage read-only reference plugins with `.IsReadOnly = $true`; write `-P:` plugins file as UTF-8 without BOM.
- Use `Start-Process -FilePath $XEditExe -ArgumentList ... -WindowStyle Normal -Wait`.
- Before launch, capture `[System.IO.File]::ReadAllLines($XEditMainLog).Length`; after exit, slice newly appended lines into a timestamped project log.
- Hand off GUI launches to the user (`pwsh -ExecutionPolicy Bypass -File <Launcher.ps1> -Mode Apply`) rather than spawning interactive `xSF1Edit.exe` windows inside headless agent shells.

## 5. Mandatory Pre-Deploy Validation Checklist

Before deploying any new or edited `.pas` script:
1. **Static grep for forbidden JvInterpreter tokens:** Confirm `0` hits for `Cardinal(`, `TObject(`, `Integer(`, `IInterface(`, `Pointer(`, `Format(`, `BoolToStr(`, `FileFormIDtoLoadOrderFormID`, and `array of`.
2. **Block balance check:** Verify `begin`/`try`/`case` vs `end` counts balance across every procedure and function.
3. **Identifier cross-audit:** Extract all called function/procedure identifiers in the new script and confirm every non-local call appears in existing working scripts under `<xEditDir>\Edit Scripts\*.pas`.
4. **PowerShell AST check:** Verify any launcher script parses with `0` errors via `[System.Management.Automation.Language.Parser]::ParseFile(...)`.
5. **Dry-run stage check:** Run `-Mode StageOnly` to confirm manifests exist, `.pas` scripts deploy, `.sf1viewsettings` syncs, and BA2 hardlinks succeed.
6. **Plugin Header Metadata & Clean-Master Hook (`starfield-xedit-reference` Standard):** Every script creating a new plugin via `AddNewFileName(outFileName, True)` + `SetIsESM(targetFile, True)` MUST also auto-populate `TES4.CNAM` (author handle, preferring Bethesda Creations handle; pulled from `my-modding-profile` when present or a top-of-script constant / empty-initialized `InputQuery`) and `TES4.SNAM` (`v<X.Y.Z> - <Brief plain-English description>`, auto-stamped from script version, pure 7-bit ASCII, `<= 200` chars), and remind or run `CleanMasters` + `SortMasters` and `Check for Errors` (`0` errors) before release. Verified `[PASS]` on `SF1Edit 4.1.5t x64` (2026-12-14): `hdr := ElementBySignature(aFile, 'TES4')` (or `ElementByIndex(aFile, 0)`) with `SetElementEditValues(hdr, 'CNAM', ...)` and `SetElementEditValues(hdr, 'SNAM', ...)` (or `Add(hdr, 'SNAM', True)` + `SetEditValue(...)` when `SNAM` is absent) cleanly writes Author and Description subrecords in `TES4` without error.

## Invariants (Do Not Break)

- **Native 64-bit Executable:** Target `<xEditDir>\xSF1Edit.exe` (xEdit `4.1.5t+`) and never invoke legacy `SF1Edit64.exe` / `xSF1Edit64.exe` or spawn interactive GUI windows from headless agent shells.
- **Hardened JvInterpreter Safety (`4.1.5t`):** Nest `Assigned(...)` checks (zero `and`/`or` short-circuiting), ban expression typecasts (`Cardinal(x)`, `TObject(x)`, `IInterface(x)`, `Pointer(x)`, and object/interface `Integer(x)`), `Format()`, `BoolToStr`, and `FileFormIDtoLoadOrderFormID`, use named `DefType` constants, wrap `$80000000`–`$FFFFFFFF` hex literals in `Integer(...)` when signed `Integer` is needed (or `StrToInt64Def` to signed 32-bit for strings), pass only whole variables to `var` parameters, respect `RemoveNode` / `Compare To` write guards, verify `Equals(GetFile(ov), gTargetFile)`, add `GetFile(MasterOrSelf(lnk))` + transitive masters before `ElementAssign`, prune `NULL` slots backwards *after* appending + sync `KSIZ`, and never overwrite later-loading protected overhaul winners.
- **New-Plugin `TES4` Header & Master Cleanliness:** Any script creating a plugin via `AddNewFileName(..., True)` + `SetIsESM(..., True)` must auto-populate `TES4.CNAM` + `TES4.SNAM` and enforce `CleanMasters`, `SortMasters`, and `0`-error `Check for Errors` per `starfield-xedit-reference`.
