#Requires -Version 7.0
<#
.SYNOPSIS
    Deterministic pre-flight static linter for xEdit / SF1Edit 4.1.5t JvInterpreter Pascal (.pas) Edit Scripts.
.DESCRIPTION
    Validates one or more xEdit .pas files (or an Edit Scripts directory) before deployment:
      1. Pure 7-bit ASCII (zero bytes > 0x7F, zero UTF-8 BOM) and Windows CRLF line endings (zero bare LF).
      2. Custom script naming hygiene (_ prefix, top-of-file 'Version: X.Y.Z' banner, unit == filename stem).
      3. Duplicate 'unit <Name>;' collision detection across sibling .pas files in the directory.
      4. Comment- and string-stripped token & line analysis:
         - Balanced begin / try / case .. end blocks and trailing 'end.'
         - Zero JvInterpreter expression typecasts (Cardinal(, TObject(, IInterface(, Pointer(, TForm(, etc.;
           Integer( allowed strictly for unsigned 32-bit hex literals Integer($80000000..$FFFFFFFF))
         - Zero Assigned(...) combined with 'and' / 'or' on the same condition (no short-circuiting)
         - Zero banned tokens: BoolToStr(, FileFormIDtoLoadOrderFormID(, IntToHex64(, direct := GetLoadOrderFormID( assignment, #$ hex char literals,
           << / >> shifts, TListBox / .Selected[, crHourGlass, crDefault, WorkAreaWidth/Height, DesktopWidth/Height
         - Zero uncast $80000000..$FFFFFFFF hex literals (4.1.5t unsigned LongWord overflow)
         - Zero zero-arg AddNewFile calls (must use AddNewFileName(..., True) + SetIsESM)
         - InputQuery empty-string var initialization guard (<var> := ''; before InputQuery)
         - New-plugin TES4.CNAM and TES4.SNAM population check whenever AddNewFileName is called
#>
[CmdletBinding()]
param(
    # lint_ps7: require-nonempty
    [Parameter(Mandatory = $true, Position = 0)]
    [string[]]$LiteralPath,

    [switch]$AllowUnprefixed,
    [switch]$Quiet
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false

function ConvertTo-MaskedPascalCode {
    param([string]$Text)
    $sb = [System.Text.StringBuilder]::new($Text.Length)
    $len = $Text.Length
    $i = 0
    while ($i -lt $len) {
        $c = $Text[$i]
        # Line comment //
        if ($c -eq '/' -and ($i + 1) -lt $len -and $Text[$i + 1] -eq '/') {
            while ($i -lt $len -and $Text[$i] -ne "`r" -and $Text[$i] -ne "`n") {
                [void]$sb.Append(' ')
                $i++
            }
            continue
        }
        # Brace comment { ... }
        if ($c -eq '{') {
            [void]$sb.Append(' ')
            $i++
            while ($i -lt $len -and $Text[$i] -ne '}') {
                if ($Text[$i] -eq "`r" -or $Text[$i] -eq "`n") {
                    [void]$sb.Append($Text[$i])
                }
                else {
                    [void]$sb.Append(' ')
                }
                $i++
            }
            if ($i -lt $len -and $Text[$i] -eq '}') {
                [void]$sb.Append(' ')
                $i++
            }
            continue
        }
        # Paren-star comment (* ... *)
        if ($c -eq '(' -and ($i + 1) -lt $len -and $Text[$i + 1] -eq '*') {
            [void]$sb.Append('  ')
            $i += 2
            while ($i -lt $len) {
                if ($Text[$i] -eq '*' -and ($i + 1) -lt $len -and $Text[$i + 1] -eq ')') {
                    [void]$sb.Append('  ')
                    $i += 2
                    break
                }
                if ($Text[$i] -eq "`r" -or $Text[$i] -eq "`n") {
                    [void]$sb.Append($Text[$i])
                }
                else {
                    [void]$sb.Append(' ')
                }
                $i++
            }
            continue
        }
        # Single-quoted string literal '...'
        if ($c -eq '''') {
            [void]$sb.Append('''')
            $i++
            while ($i -lt $len) {
                if ($Text[$i] -eq '''') {
                    if (($i + 1) -lt $len -and $Text[$i + 1] -eq '''') {
                        [void]$sb.Append('  ')
                        $i += 2
                        continue
                    }
                    [void]$sb.Append('''')
                    $i++
                    break
                }
                if ($Text[$i] -eq "`r" -or $Text[$i] -eq "`n") {
                    [void]$sb.Append($Text[$i])
                }
                else {
                    [void]$sb.Append('_')
                }
                $i++
            }
            continue
        }

        [void]$sb.Append($c)
        $i++
    }
    return $sb.ToString()
}

$targetFiles = [System.Collections.Generic.List[System.IO.FileInfo]]::new()
$scanDirsForDupUnits = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)

foreach ($p in $LiteralPath) {
    if (-not (Test-Path -LiteralPath $p)) {
        throw "Path not found: $p"
    }
    $item = Get-Item -LiteralPath $p
    if ($item.PSIsContainer) {
        [void]$scanDirsForDupUnits.Add($item.FullName)
        $filter = if ($AllowUnprefixed) { '*.pas' } else { '_*.pas' }
        foreach ($f in (Get-ChildItem -LiteralPath $item.FullName -Filter $filter -File | Sort-Object Name)) {
            if ($f.Name.Equals('_newscript_.pas', [System.StringComparison]::OrdinalIgnoreCase)) {
                continue
            }
            $targetFiles.Add($f)
        }
    }
    else {
        $targetFiles.Add([System.IO.FileInfo]$item)
        if ($null -ne $item.Directory) {
            [void]$scanDirsForDupUnits.Add($item.Directory.FullName)
        }
    }
}

if ($targetFiles.Count -eq 0) {
    throw 'No .pas files matched for linting.'
}

$failures = [System.Collections.Generic.List[string]]::new()

# 1. Duplicate unit declaration scan across sibling custom _*.pas files in each directory
foreach ($dirPath in $scanDirsForDupUnits) {
    $unitMap = @{}
    foreach ($sib in (Get-ChildItem -LiteralPath $dirPath -Filter '_*.pas' -File)) {
        if ($sib.Name.Equals('_newscript_.pas', [System.StringComparison]::OrdinalIgnoreCase)) {
            continue
        }
        $rawSib = [System.IO.File]::ReadAllText($sib.FullName, [System.Text.Encoding]::ASCII)
        $maskedSib = ConvertTo-MaskedPascalCode -Text $rawSib
        $mUnit = [regex]::Match($maskedSib, '(?im)^\s*unit\s+([A-Za-z_][A-Za-z0-9_]*)\s*;')
        if ($mUnit.Success) {
            $uKey = $mUnit.Groups[1].Value.ToLowerInvariant()
            if ($unitMap.ContainsKey($uKey)) {
                $failures.Add("[$($sib.Name)] Duplicate unit '$($mUnit.Groups[1].Value)' collides with '$($unitMap[$uKey])' in '$dirPath' (causes JvInterpreter parser errors).")
            }
            else {
                $unitMap[$uKey] = $sib.Name
            }
        }
    }
}

# 2. Per-file static checks
$bannedCastTypes = @(
    'Cardinal', 'TObject', 'IInterface', 'Pointer', 'PChar', 'PWideChar',
    'TForm', 'TControl', 'TWinControl', 'TComponent', 'TButton', 'TEdit',
    'TLabeledEdit', 'TCheckBox', 'TComboBox', 'TListBox', 'TCheckListBox',
    'TListView', 'TPanel', 'TLabel', 'TMemo', 'TRichEdit', 'TStringList', 'TStrings', 'TList'
)
$castRegex = '(?i)\b(' + ($bannedCastTypes -join '|') + ')\s*\('

foreach ($file in $targetFiles) {
    $fn = $file.Name
    $stem = [System.IO.Path]::GetFileNameWithoutExtension($fn)
    $bytes = [System.IO.File]::ReadAllBytes($file.FullName)

    # Check A: UTF-8 BOM & Pure 7-bit ASCII
    if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
        $failures.Add("[$fn] File starts with a UTF-8 BOM (must be pure 7-bit ASCII without BOM).")
    }
    $badByteOffset = -1
    $badByteVal = 0
    for ($bIdx = 0; $bIdx -lt $bytes.Length; $bIdx++) {
        if ($bytes[$bIdx] -gt 127) {
            $badByteOffset = $bIdx
            $badByteVal = $bytes[$bIdx]
            break
        }
    }
    if ($badByteOffset -ge 0) {
        $failures.Add(("[$fn] Non-ASCII byte 0x{0:X2} at byte offset {1} (pure 7-bit ASCII required for SynEdit)." -f $badByteVal, $badByteOffset))
    }

    # Check B: Windows CRLF line endings
    $bareLfLine = 0
    $curLine = 1
    for ($bIdx = 0; $bIdx -lt $bytes.Length; $bIdx++) {
        if ($bytes[$bIdx] -eq 10) {
            if ($bIdx -eq 0 -or $bytes[$bIdx - 1] -ne 13) {
                $bareLfLine = $curLine
                break
            }
            $curLine++
        }
    }
    if ($bareLfLine -gt 0) {
        $failures.Add("[$fn] Bare LF (Unix newline) detected on line $bareLfLine (Windows CRLF required).")
    }

    $rawText = [System.Text.Encoding]::ASCII.GetString($bytes)

    # Check C: Leading underscore & top-of-file Version header
    if (-not $AllowUnprefixed) {
        if (-not $fn.StartsWith('_')) {
            $failures.Add("[$fn] Custom script filename must start with '_'.")
        }
        $headPreview = ($rawText -split "`r?`n" | Select-Object -First 15) -join "`n"
        if ($headPreview -notmatch '(?im)^\s*\*?\s*Version\s*:\s*\d+\.\d+') {
            $failures.Add("[$fn] Missing 'Version: X.Y.Z (YYYY-MM-DD)' banner in top 15 header lines.")
        }
    }

    $masked = ConvertTo-MaskedPascalCode -Text $rawText
    $maskedLines = $masked -split "`r?`n"

    # Check D: unit identifier matches filename stem
    $mUnit = [regex]::Match($masked, '(?im)^\s*unit\s+([A-Za-z_][A-Za-z0-9_]*)\s*;')
    if (-not $mUnit.Success) {
        $failures.Add("[$fn] Missing 'unit <Name>;' declaration.")
    }
    elseif (-not $mUnit.Groups[1].Value.Equals($stem, [System.StringComparison]::OrdinalIgnoreCase)) {
        $failures.Add("[$fn] Unit name '$($mUnit.Groups[1].Value)' does not match filename stem '$stem'.")
    }

    # Check E: Balanced begin/try/case vs end, and trailing end.
    $openBlocks = ([regex]::Matches($masked, '(?i)\b(begin|try|case)\b')).Count
    $closeEnds = ([regex]::Matches($masked, '(?i)\bend\b\s*(?!\.)')).Count
    if ($openBlocks -ne $closeEnds) {
        $failures.Add("[$fn] Unbalanced Pascal blocks: open (begin/try/case) = $openBlocks, close (end) = $closeEnds.")
    }
    if ($masked -notmatch '(?is)\bend\s*\.\s*\z') {
        $failures.Add("[$fn] Missing final 'end.' terminator.")
    }

    # Check F: Line-by-line JvInterpreter dialect & 4.1.5t checks
    for ($lnIdx = 0; $lnIdx -lt $maskedLines.Count; $lnIdx++) {
        $ln = $maskedLines[$lnIdx]
        $lnNum = $lnIdx + 1

        if ($ln -match $castRegex) {
            $failures.Add("[${fn}:${lnNum}] Forbidden JvInterpreter expression typecast '$($Matches[1])(...)'.")
        }

        # Integer(...) cast check: only Integer($80000000..$FFFFFFFF) is permitted
        foreach ($mInt in [regex]::Matches($ln, '(?i)\bInteger\s*\(\s*([^\)]+)\)')) {
            $inner = $mInt.Groups[1].Value.Trim()
            if ($inner -notmatch '^\$[89A-Fa-f][0-9A-Fa-f]{7}$') {
                $failures.Add(("[{0}:{1}] Forbidden Integer({2}) cast (only Integer($80000000..$FFFFFFFF) is valid in 4.1.5t)." -f $fn, $lnNum, $inner))
            }
        }

        # Bare unsigned 32-bit hex literal $80000000..$FFFFFFFF outside Integer(...)
        foreach ($mHex in [regex]::Matches($ln, '\$[89A-Fa-f][0-9A-Fa-f]{7}\b')) {
            $prefixSlice = $ln.Substring(0, $mHex.Index)
            if ($prefixSlice -notmatch '(?i)\bInteger\s*\(\s*$') {
                $failures.Add("[${fn}:${lnNum}] Unwrapped unsigned hex literal '$($mHex.Value)' overflows 32-bit Integer in 4.1.5t (wrap in Integer(...) or use StrToInt64Def).")
            }
        }

        # No boolean short-circuiting with Assigned(...)
        if ($ln -match '(?i)\bAssigned\s*\([^\)]+\)\s*(and|or)\b' -or $ln -match '(?i)\b(and|or)\s*(not\s+)?Assigned\s*\(') {
            $failures.Add("[${fn}:${lnNum}] Assigned(...) combined with 'and'/'or' (JvInterpreter has no short-circuiting; nest 'if Assigned(...) then if ...').")
        }

        if ($ln -match '(?i)\bBoolToStr\s*\(') {
            $failures.Add("[${fn}:${lnNum}] Forbidden call 'BoolToStr(' (define a local helper function).")
        }
        if ($ln -match '(?i)\bFileFormIDtoLoadOrderFormID\s*\(') {
            $failures.Add("[${fn}:${lnNum}] Forbidden call 'FileFormIDtoLoadOrderFormID(' (unreliable on Starfield FE/FD masters).")
        }
        if ($ln -match '(?i)\bIntToHex64\s*\(') {
            $failures.Add("[${fn}:${lnNum}] Forbidden call 'IntToHex64(' (sign-extends negative signed-32 FE/FD FormIDs to 16 digits; use IntToHex(..., 8)).")
        }
        if ($ln -match '(?i):\s*=\s*GetLoadOrderFormID\s*\(') {
            $failures.Add("[${fn}:${lnNum}] Direct assignment from 'GetLoadOrderFormID(' overflows signed 32-bit Integer on FE/FD FormIDs; wrap directly in IntToHex(GetLoadOrderFormID(...), 8).")
        }
        if ($ln -match '#\$[0-9A-Fa-f]+') {
            $failures.Add(("[{0}:{1}] Forbidden hex char literal #$... (use decimal #9/#10/#13 or Chr())." -f $fn, $lnNum))
        }
        if ($ln -match '<<|>>') {
            $failures.Add("[${fn}:${lnNum}] Forbidden '<<' or '>>' bit-shift operator (returns junk in xEdit; use 'shl' / 'shr').")
        }
        if ($ln -match '(?i)\.Selected\s*\[') {
            $failures.Add("[${fn}:${lnNum}] Forbidden '.Selected[i]' indexed access (TCustomListBox.Selected[i] throws 'Not enough parameters' in 4.1.5t; use TListView.Items.Item[i].Selected).")
        }
        if ($ln -match '(?i)\b(crHourGlass|crDefault|WorkAreaWidth|WorkAreaHeight|DesktopWidth|DesktopHeight)\b') {
            $failures.Add("[${fn}:${lnNum}] Unregistered VCL symbol '$($Matches[1])' (not in xSFEdit.exe JvInterpreter adapter).")
        }
        if ($ln -match '(?i)\bAddNewFile\b(?!Name)') {
            $failures.Add("[${fn}:${lnNum}] Forbidden zero-arg 'AddNewFile' (creates .esp; use AddNewFileName(outName, True) + SetIsESM).")
        }
        if ($ln -match '(?i)\bDefType\s*\([^\)]+\)\s*(=|<>|<|>|<=|>=)\s*\d+') {
            $failures.Add("[${fn}:${lnNum}] Raw numeric DefType comparison (broken by 4.1.5t dtSubRecordRecursive shift; use named dt* constants or DefTypeAsText).")
        }
    }

    # Check G: InputQuery empty-string var guard
    foreach ($mIq in [regex]::Matches($masked, '(?is)\bInputQuery\s*\([^,]+,[^,]+,\s*([A-Za-z_][A-Za-z0-9_]*)\s*\)')) {
        $varName = [regex]::Escape($mIq.Groups[1].Value)
        $beforeIq = $masked.Substring(0, $mIq.Index)
        if ($beforeIq -notmatch "(?is)\b${varName}\s*:=\s*''\s*;") {
            $failures.Add("[$fn] InputQuery var '$($mIq.Groups[1].Value)' must be initialized to '''' before InputQuery (prevents JvInterpreter UTF-16LE CJK bug).")
        }
    }

    # Check H: Plugin-creating scripts must call SetIsESM and populate TES4 CNAM + SNAM
    if ($masked -match '(?i)\bAddNewFileName\s*\(') {
        if ($masked -notmatch '(?i)\bSetIsESM\s*\(') {
            $failures.Add("[$fn] Calls AddNewFileName without SetIsESM(..., True).")
        }
        if ($rawText -notmatch 'CNAM' -or $rawText -notmatch 'SNAM') {
            $failures.Add("[$fn] Calls AddNewFileName without populating TES4 'CNAM' (Author) and 'SNAM' (Description).")
        }
    }
}

if ($failures.Count -gt 0) {
    foreach ($err in $failures) {
        Write-Host "[LINT-FAIL] $err" -ForegroundColor Red
    }
    throw ("xEdit Pascal static lint failed with {0} issue(s) across {1} file(s)." -f $failures.Count, $targetFiles.Count)
}

if (-not $Quiet) {
    Write-Host ("[LINT-PASS] Verified {0} xEdit Pascal script(s): pure 7-bit ASCII, CRLF, balanced blocks, 0 JvInterpreter 4.1.5t hazards." -f $targetFiles.Count) -ForegroundColor Green
}
