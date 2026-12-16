#!/usr/bin/env python3
"""Deterministic pre-flight static linter for xEdit / SF1Edit 4.1.5t JvInterpreter Pascal (.pas) Edit Scripts.

Validates one or more xEdit .pas files (or an Edit Scripts directory) before deployment:
  1. Pure 7-bit ASCII (zero bytes > 0x7F, zero UTF-8 BOM) and Windows CRLF line endings (zero bare LF).
  2. Custom script naming hygiene (_ prefix, top-of-file 'Version: X.Y.Z' banner, unit == filename stem).
  3. Duplicate 'unit <Name>;' collision detection across sibling _*.pas files in the directory.
  4. Comment- and string-stripped token & line analysis:
     - Balanced begin / try / case .. end blocks and trailing 'end.'
     - Zero JvInterpreter expression typecasts (Cardinal(, TObject(, IInterface(, Pointer(, TForm(, etc.;
       Integer( allowed strictly for unsigned 32-bit hex literals Integer($80000000..$FFFFFFFF))
     - Zero Assigned(...) combined with 'and' / 'or' on the same condition (no short-circuiting)
     - Zero banned tokens: BoolToStr(, FileFormIDtoLoadOrderFormID(, IntToHex64(, direct := GetLoadOrderFormID( assignment, #$ hex char literals,
       << / >> shifts, .Selected[, crHourGlass, crDefault, WorkAreaWidth/Height, DesktopWidth/Height
     - Zero uncast $80000000..$FFFFFFFF hex literals (4.1.5t unsigned LongWord overflow)
     - Zero zero-arg AddNewFile calls (must use AddNewFileName(..., True) + SetIsESM)
     - Zero raw numeric DefType comparisons (4.1.5t dtSubRecordRecursive shift)
     - InputQuery empty-string var initialization guard (<var> := ''; before InputQuery)
     - New-plugin TES4.CNAM and TES4.SNAM population check whenever AddNewFileName is called
"""
import argparse
import os
import re
import sys


BANNED_CAST_TYPES = (
    "Cardinal", "TObject", "IInterface", "Pointer", "PChar", "PWideChar",
    "TForm", "TControl", "TWinControl", "TComponent", "TButton", "TEdit",
    "TLabeledEdit", "TCheckBox", "TComboBox", "TListBox", "TCheckListBox",
    "TListView", "TPanel", "TLabel", "TMemo", "TRichEdit", "TStringList", "TStrings", "TList",
)
CAST_RE = re.compile(r"(?i)\b(" + "|".join(BANNED_CAST_TYPES) + r")\s*\(")


def mask_pascal_code(text: str) -> str:
    out = []
    i = 0
    n = len(text)
    while i < n:
        c = text[i]
        if c == "/" and (i + 1) < n and text[i + 1] == "/":
            while i < n and text[i] not in "\r\n":
                out.append(" ")
                i += 1
            continue
        if c == "{":
            out.append(" ")
            i += 1
            while i < n and text[i] != "}":
                out.append(text[i] if text[i] in "\r\n" else " ")
                i += 1
            if i < n and text[i] == "}":
                out.append(" ")
                i += 1
            continue
        if c == "(" and (i + 1) < n and text[i + 1] == "*":
            out.append("  ")
            i += 2
            while i < n:
                if text[i] == "*" and (i + 1) < n and text[i + 1] == ")":
                    out.append("  ")
                    i += 2
                    break
                out.append(text[i] if text[i] in "\r\n" else " ")
                i += 1
            continue
        if c == "'":
            out.append("'")
            i += 1
            while i < n:
                if text[i] == "'":
                    if (i + 1) < n and text[i + 1] == "'":
                        out.append("  ")
                        i += 2
                        continue
                    out.append("'")
                    i += 1
                    break
                out.append(text[i] if text[i] in "\r\n" else "_")
                i += 1
            continue
        out.append(c)
        i += 1
    return "".join(out)


def lint_paths(paths, allow_unprefixed: bool = False, quiet: bool = False) -> int:
    target_files = []
    scan_dirs = set()

    for p in paths:
        if not os.path.exists(p):
            print(f"[LINT-FAIL] Path not found: {p}", file=sys.stderr)
            return 1
        if os.path.isdir(p):
            abs_dir = os.path.abspath(p)
            scan_dirs.add(abs_dir)
            for fn in sorted(os.listdir(abs_dir)):
                if not fn.lower().endswith(".pas"):
                    continue
                if fn.lower() == "_newscript_.pas":
                    continue
                if not allow_unprefixed and not fn.startswith("_"):
                    continue
                full = os.path.join(abs_dir, fn)
                if os.path.isfile(full):
                    target_files.append(full)
        else:
            abs_f = os.path.abspath(p)
            target_files.append(abs_f)
            scan_dirs.add(os.path.dirname(abs_f))

    if not target_files:
        print("[LINT-FAIL] No .pas files matched for linting.", file=sys.stderr)
        return 1

    failures = []

    # 1. Duplicate unit scan across sibling _*.pas files
    for d in sorted(scan_dirs):
        unit_map = {}
        if not os.path.isdir(d):
            continue
        for sib in sorted(os.listdir(d)):
            if not (sib.startswith("_") and sib.lower().endswith(".pas")):
                continue
            if sib.lower() == "_newscript_.pas":
                continue
            sib_path = os.path.join(d, sib)
            if not os.path.isfile(sib_path):
                continue
            raw_sib = open(sib_path, "rb").read().decode("ascii", errors="replace")
            masked_sib = mask_pascal_code(raw_sib)
            m_u = re.search(r"(?im)^\s*unit\s+([A-Za-z_][A-Za-z0-9_]*)\s*;", masked_sib)
            if m_u:
                ukey = m_u.group(1).lower()
                if ukey in unit_map:
                    failures.append(
                        f"[{sib}] Duplicate unit '{m_u.group(1)}' collides with '{unit_map[ukey]}' in '{d}'."
                    )
                else:
                    unit_map[ukey] = sib

    # 2. Per-file checks
    for fp in target_files:
        fn = os.path.basename(fp)
        stem = os.path.splitext(fn)[0]
        raw_bytes = open(fp, "rb").read()

        if raw_bytes.startswith(b"\xef\xbb\xbf"):
            failures.append(f"[{fn}] File starts with a UTF-8 BOM (must be pure 7-bit ASCII without BOM).")
        for idx, b in enumerate(raw_bytes):
            if b > 127:
                failures.append(f"[{fn}] Non-ASCII byte 0x{b:02X} at byte offset {idx} (pure 7-bit ASCII required).")
                break

        cur_line = 1
        for idx, b in enumerate(raw_bytes):
            if b == 10:
                if idx == 0 or raw_bytes[idx - 1] != 13:
                    failures.append(f"[{fn}] Bare LF (Unix newline) detected on line {cur_line} (Windows CRLF required).")
                    break
                cur_line += 1

        raw_text = raw_bytes.decode("ascii", errors="replace")
        if not allow_unprefixed:
            if not fn.startswith("_"):
                failures.append(f"[{fn}] Custom script filename must start with '_'.")
            head15 = "\n".join(raw_text.splitlines()[:15])
            if not re.search(r"(?im)^\s*\*?\s*Version\s*:\s*\d+\.\d+", head15):
                failures.append(f"[{fn}] Missing 'Version: X.Y.Z (YYYY-MM-DD)' banner in top 15 header lines.")

        masked = mask_pascal_code(raw_text)
        m_unit = re.search(r"(?im)^\s*unit\s+([A-Za-z_][A-Za-z0-9_]*)\s*;", masked)
        if not m_unit:
            failures.append(f"[{fn}] Missing 'unit <Name>;' declaration.")
        elif m_unit.group(1).lower() != stem.lower():
            failures.append(f"[{fn}] Unit name '{m_unit.group(1)}' does not match filename stem '{stem}'.")

        open_blocks = len(re.findall(r"(?i)\b(begin|try|case)\b", masked))
        close_ends = len(re.findall(r"(?i)\bend\b\s*(?!\.)", masked))
        if open_blocks != close_ends:
            failures.append(
                f"[{fn}] Unbalanced Pascal blocks: open (begin/try/case) = {open_blocks}, close (end) = {close_ends}."
            )
        if not re.search(r"(?is)\bend\s*\.\s*\Z", masked):
            failures.append(f"[{fn}] Missing final 'end.' terminator.")

        for ln_num, ln in enumerate(masked.splitlines(), 1):
            m_cast = CAST_RE.search(ln)
            if m_cast:
                failures.append(f"[{fn}:{ln_num}] Forbidden JvInterpreter expression typecast '{m_cast.group(1)}(...)'.")

            for m_int in re.finditer(r"(?i)\bInteger\s*\(\s*([^\)]+)\)", ln):
                inner = m_int.group(1).strip()
                if not re.match(r"^\$[89A-Fa-f][0-9A-Fa-f]{7}$", inner):
                    failures.append(
                        f"[{fn}:{ln_num}] Forbidden Integer({inner}) cast (only Integer($80000000..$FFFFFFFF) is valid in 4.1.5t)."
                    )

            for m_hex in re.finditer(r"\$[89A-Fa-f][0-9A-Fa-f]{7}\b", ln):
                prefix_slice = ln[: m_hex.start()]
                if not re.search(r"(?i)\bInteger\s*\(\s*$", prefix_slice):
                    failures.append(
                        f"[{fn}:{ln_num}] Unwrapped unsigned hex literal '{m_hex.group(0)}' overflows 32-bit Integer in 4.1.5t."
                    )

            if re.search(r"(?i)\bAssigned\s*\([^\)]+\)\s*(and|or)\b", ln) or re.search(
                r"(?i)\b(and|or)\s*(not\s+)?Assigned\s*\(", ln
            ):
                failures.append(
                    f"[{fn}:{ln_num}] Assigned(...) combined with 'and'/'or' (no short-circuiting; nest 'if Assigned(...) then if ...')."
                )

            if re.search(r"(?i)\bBoolToStr\s*\(", ln):
                failures.append(f"[{fn}:{ln_num}] Forbidden call 'BoolToStr(' (define a local helper function).")
            if re.search(r"(?i)\bFileFormIDtoLoadOrderFormID\s*\(", ln):
                failures.append(f"[{fn}:{ln_num}] Forbidden call 'FileFormIDtoLoadOrderFormID(' (unreliable on FE/FD masters).")
            if re.search(r"(?i)\bIntToHex64\s*\(", ln):
                failures.append(f"[{fn}:{ln_num}] Forbidden call 'IntToHex64(' (sign-extends negative FE/FD FormIDs; use IntToHex(..., 8)).")
            if re.search(r"(?i):\s*=\s*GetLoadOrderFormID\s*\(", ln):
                failures.append(
                    f"[{fn}:{ln_num}] Direct assignment from 'GetLoadOrderFormID(' overflows signed 32-bit Integer on FE/FD FormIDs; wrap directly in IntToHex(GetLoadOrderFormID(...), 8)."
                )
            if re.search(r"#\$[0-9A-Fa-f]+", ln):
                failures.append(f"[{fn}:{ln_num}] Forbidden hex char literal '#$...' (use decimal #9/#10/#13 or Chr()).")
            if re.search(r"<<|>>", ln):
                failures.append(f"[{fn}:{ln_num}] Forbidden '<<' or '>>' bit-shift operator (use 'shl' / 'shr').")
            if re.search(r"(?i)\.Selected\s*\[", ln):
                failures.append(f"[{fn}:{ln_num}] Forbidden '.Selected[i]' access (use non-virtual TListView.Items.Item[i].Selected).")
            m_vcl = re.search(r"(?i)\b(crHourGlass|crDefault|WorkAreaWidth|WorkAreaHeight|DesktopWidth|DesktopHeight)\b", ln)
            if m_vcl:
                failures.append(f"[{fn}:{ln_num}] Unregistered VCL symbol '{m_vcl.group(1)}'.")
            if re.search(r"(?i)\bAddNewFile\b(?!Name)", ln):
                failures.append(f"[{fn}:{ln_num}] Forbidden zero-arg 'AddNewFile' (use AddNewFileName(outName, True) + SetIsESM).")
            if re.search(r"(?i)\bDefType\s*\([^\)]+\)\s*(=|<>|<|>|<=|>=)\s*\d+", ln):
                failures.append(f"[{fn}:{ln_num}] Raw numeric DefType comparison (use named dt* constants or DefTypeAsText).")

        for m_iq in re.finditer(r"(?is)\bInputQuery\s*\([^,]+,[^,]+,\s*([A-Za-z_][A-Za-z0-9_]*)\s*\)", masked):
            vname = re.escape(m_iq.group(1))
            before_iq = masked[: m_iq.start()]
            if not re.search(rf"(?is)\b{vname}\s*:=\s*''\s*;", before_iq):
                failures.append(
                    f"[{fn}] InputQuery var '{m_iq.group(1)}' must be initialized to '' before InputQuery."
                )

        if re.search(r"(?i)\bAddNewFileName\s*\(", masked):
            if not re.search(r"(?i)\bSetIsESM\s*\(", masked):
                failures.append(f"[{fn}] Calls AddNewFileName without SetIsESM(..., True).")
            if "CNAM" not in raw_text or "SNAM" not in raw_text:
                failures.append(f"[{fn}] Calls AddNewFileName without populating TES4 'CNAM' and 'SNAM'.")

    if failures:
        for err in failures:
            print(f"[LINT-FAIL] {err}", file=sys.stderr)
        print(
            f"xEdit Pascal static lint failed with {len(failures)} issue(s) across {len(target_files)} file(s).",
            file=sys.stderr,
        )
        return 1

    if not quiet:
        print(
            f"[LINT-PASS] Verified {len(target_files)} xEdit Pascal script(s): pure 7-bit ASCII, CRLF, balanced blocks, 0 JvInterpreter 4.1.5t hazards."
        )
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description="Static pre-flight linter for xEdit 4.1.5t JvInterpreter .pas scripts.")
    ap.add_argument("paths", nargs="+", help="One or more .pas files or Edit Scripts directories.")
    ap.add_argument("--allow-unprefixed", action="store_true", help="Allow filenames without leading '_' or Version banner.")
    ap.add_argument("--quiet", action="store_true", help="Suppress PASS message.")
    args = ap.parse_args()
    return lint_paths(args.paths, allow_unprefixed=args.allow_unprefixed, quiet=args.quiet)


if __name__ == "__main__":
    sys.exit(main())
