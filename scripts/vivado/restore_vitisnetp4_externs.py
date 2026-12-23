#!/usr/bin/env python3
"""Restore omitted VitisNetP4 3.0 externs before compiling the C driver.

Pass the generated IP directory after Vivado generates the simulation and
software-driver targets. Use outputs from the same IP build. After running
this script, rebuild with make -C IP_DIR/src/sw/drivers.
"""

import argparse
from pathlib import Path
import re
from tempfile import NamedTemporaryFile


COUNTER_FIELDS = ("NumCounters", "Width")
REGISTER_FIELDS = ("version", "table_id", "largest_index", "data_size")


def one(pattern, source):
    matches = list(re.finditer(pattern, source, re.MULTILINE))
    if len(matches) != 1:
        raise ValueError(f"expected one match for {pattern}, found {len(matches)}")
    return matches[0][1]


def sv_list(package, kind):
    members = one(
        rf"\bXilVitisNetP4Target{kind}Config XilVitisNetP4{kind}List\[\]\s*="
        r"\s*'?\{([^}]*)\};",
        package,
    )
    return [symbol.strip() for symbol in members.split(",")]


def descriptor(package, header, ip_name, symbol, kind):
    block = one(
        rf"\bXilVitisNetP4Target{kind}Config {re.escape(symbol)}\s*="
        r"\s*'\{([\s\S]*?)^\s*\};",
        package,
    )
    fields = dict(re.findall(r"^\s*(\w+)\s*:\s*(.*?)\s*,?\s*$", block, re.MULTILINE))
    name = one(r'^"([A-Za-z_][\w.]*)"$', fields["NameStringPtr"])
    sv_macro = one(r"^(XIL_VITIS_NET_P4_\w+_BASEADDR)$", fields["BaseAddr"])
    c_macro = f"XIL_VITIS_NET_P4_{ip_name.upper()}_{name.upper().replace('.', '_')}_BASEADDR"
    sv_addr = one(rf"\b{sv_macro}\s*=\s*'h([\da-fA-F]+);", package)
    c_addr = one(rf"^#define {c_macro}\s+\(0x([\da-fA-F]+)\)", header)
    if int(sv_addr, 16) != int(c_addr, 16):
        raise ValueError(f"SystemVerilog and C disagree on the address of {name}")

    config = {"BaseAddr": c_macro}
    if kind == "Counter":
        config["CounterType"] = one(r"^(XIL_VITIS_NET_P4_COUNTER_\w+)$", fields["CounterType"])
        numeric_fields = COUNTER_FIELDS
    else:
        numeric_fields = REGISTER_FIELDS
        if fields["InitialData"] != "'{default: '0}":
            raise ValueError(f"unsupported register initializer for {name}")
        config["InitialData"] = "{0}"
        config["dram"] = {"1'b0": "false", "1'b1": "true"}[fields["dram"]]
    config.update({field: one(r"^([0-9]+)$", fields[field]) for field in numeric_fields})

    lines = [
        f"static XilVitisNetP4Target{kind}Config {symbol} = {{",
        f'    .NameStringPtr = "{name}",',
        "    .Config = {",
        *(f"        .{field} = {value}," for field, value in config.items()),
        "    },",
        "};",
    ]
    return "\n".join(lines)


def c_field(field, value):
    return rf"(\.{field}\s*=\s*){re.escape(value)}(?=\s*,)"


def restore(ip_dir):
    ip_name = one(r"^([A-Za-z_]\w*)$", ip_dir.name)
    target = ip_dir / "src/sw/drivers/target"
    defs = target / f"src/{ip_name}_defs.c"
    source = defs.read_text()
    if not re.search(r"by VitisNetP4 IP, version v3\.0 revision \d+", source):
        raise ValueError("expected a generated VitisNetP4 3.0 C driver")
    header = (target / f"inc/{ip_name}_defs.h").read_text()
    package = (ip_dir / f"src/verilog/{ip_name}_pkg.sv").read_text()

    tables = int(one(r"\bTableListSize\s*:\s*(\d+)\s*,", package))
    one(c_field("TableListSize", str(tables)), source)
    elements = tables
    missing = 0
    declarations = []
    for kind in ("Counter", "Register"):
        count = int(one(rf"\b{kind}ListSize\s*:\s*(\d+)\s*,", package))
        elements += count
        c_count = int(one(rf"\.{kind}ListSize\s*=\s*(\d+)\s*,", source))
        if c_count == count:
            continue
        if c_count:
            raise ValueError(f"C driver has a partial {kind.lower()} list")
        one(c_field(f"{kind}ListPtr", "NULL"), source)
        symbols = sv_list(package, kind)
        if len(symbols) != count or len(set(symbols)) != count:
            raise ValueError(f"inconsistent {kind.lower()} list in SystemVerilog")
        for symbol in symbols:
            one(r"^(XilVitisNetP4\w+)$", symbol)
            declarations.append(descriptor(package, header, ip_name, symbol, kind))
        list_name = f"XilVitisNetP4{kind}List"
        entries = "\n".join(f"    &{symbol}," for symbol in symbols)
        declarations.append(f"static XilVitisNetP4Target{kind}Config *{list_name}[] = {{\n{entries}\n}};")
        source = re.sub(c_field(f"{kind}ListSize", "0"), rf"\g<1>{count}", source)
        source = re.sub(c_field(f"{kind}ListPtr", "NULL"), rf"\g<1>{list_name}", source)
        missing += count

    hw_counts = re.findall(r"\bNumP4Elements\s*:\s*(\d+)\s*,", package)
    if hw_counts:
        if hw_counts != [str(elements)] * 2:
            raise ValueError("unexpected SystemVerilog interrupt or control element count")
        source, updated = re.subn(
            c_field("NumP4Elements", str(elements - missing)), rf"\g<1>{elements}", source,
        )
        if updated != 2:
            raise ValueError("unexpected C driver interrupt or control element count")
    elif re.search(r"\.NumP4Elements\s*=", source):
        raise ValueError("interrupt or control configuration appears only in the C driver")
    if not missing:
        return 0

    anchor = f"XilVitisNetP4TargetConfig XilVitisNetP4TargetConfig_{ip_name} ="
    if source.count(anchor) != 1:
        raise ValueError("expected a single C target configuration")
    generated = "\n\n".join(declarations)
    source = source.replace(anchor, f"/* Externs restored from the generated RTL package. */\n"
                            f"{generated}\n\n{anchor}", 1)
    with NamedTemporaryFile(mode="w", dir=defs.parent, delete=False) as temp:
        temp_path = Path(temp.name)
        try:
            temp.write(source)
            temp.close()
            temp_path.chmod(defs.stat().st_mode & 0o777)
            temp_path.replace(defs)
        finally:
            temp_path.unlink(missing_ok=True)
    return missing


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ip_dir", type=Path, help="generated VitisNetP4 IP directory")
    args = parser.parse_args()
    try:
        missing = restore(args.ip_dir.resolve())
    except (OSError, ValueError, KeyError) as error:
        parser.exit(1, f"{parser.prog}: {error}\n")
    print(f"Restored {missing} extern descriptors in {args.ip_dir}")


if __name__ == "__main__":
    main()
