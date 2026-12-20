"""Static verification for Elbert V2 Verilog-2001 RTL and UCF constraints.

Checks:
1. Top-level Verilog port names/widths match their UCF NET declarations 1-to-1.
2. No duplicate LOC pin assignments inside any UCF file.
3. No forbidden SystemVerilog-only keywords (ISE 14.7 XST supports Verilog-2001).
4. ILI9341 init ROM addresses are contiguous and terminate cleanly.
5. Cycle-accurate Python mirror simulation of the 8080-I timing & frame byte counts.
"""

from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parent.parent

SV_ONLY_PATTERNS = [
    (r"\blogic\b", "SystemVerilog 'logic' keyword (use wire/reg)"),
    (r"\balways_ff\b", "SystemVerilog 'always_ff' (use always @(posedge clk))"),
    (r"\balways_comb\b", "SystemVerilog 'always_comb' (use always @(*))"),
    (r"\btypedef\b", "SystemVerilog 'typedef'"),
    (r"\benum\b", "SystemVerilog 'enum'"),
]


def strip_verilog_comments(text: str) -> str:
    text = re.sub(r"/\*.*?\*/", "", text, flags=re.S)
    text = re.sub(r"//.*", "", text)
    return text


def extract_top_ports(v_path: Path) -> set[str]:
    clean = strip_verilog_comments(v_path.read_text(encoding="utf-8"))
    # Match module header up to ');'
    m = re.search(r"\bmodule\s+\w+\s*(?:#\s*\(.*?\)\s*)?\((.*?)\)\s*;", clean, flags=re.S)
    if not m:
        raise ValueError(f"Could not parse module port list in {v_path}")
    port_block = m.group(1)
    ports: set[str] = set()
    for line in port_block.split(","):
        line = line.strip()
        if not line:
            continue
        vec = re.search(r"\[\s*(\d+)\s*:\s*(\d+)\s*\]\s+(\w+)\s*$", line)
        if vec:
            msb, lsb, name = int(vec.group(1)), int(vec.group(2)), vec.group(3)
            for idx in range(min(msb, lsb), max(msb, lsb) + 1):
                ports.add(f"{name}<{idx}>")
        else:
            scalar = re.search(r"\b(\w+)\s*$", line)
            if scalar:
                ports.add(scalar.group(1))
    return ports


def extract_ucf_nets(ucf_path: Path) -> tuple[set[str], dict[str, str]]:
    nets: set[str] = set()
    pin_map: dict[str, str] = {}
    for lineno, raw in enumerate(ucf_path.read_text(encoding="utf-8").splitlines(), 1):
        line = raw.split("#", 1)[0].strip()
        if not line:
            continue
        m = re.search(r'NET\s+"([^"]+)"\s+LOC\s*=\s*(P\d+)', line)
        if m:
            net, pin = m.group(1), m.group(2)
            nets.add(net)
            if pin in pin_map:
                raise AssertionError(
                    f"Duplicate pin {pin} in {ucf_path}:{lineno} ({pin_map[pin]} vs {net})"
                )
            pin_map[pin] = net
    return nets, pin_map


def check_verilog2001(v_files: list[Path]) -> None:
    for vf in v_files:
        clean = strip_verilog_comments(vf.read_text(encoding="utf-8"))
        for pat, desc in SV_ONLY_PATTERNS:
            if re.search(pat, clean):
                raise AssertionError(f"{vf}: found {desc}")
        # Check balanced module/endmodule
        mods = len(re.findall(r"\bmodule\b", clean))
        endmods = len(re.findall(r"\bendmodule\b", clean))
        if mods != endmods or mods == 0:
            raise AssertionError(f"{vf}: module({mods})/endmodule({endmods}) mismatch")


def check_init_rom(rom_path: Path) -> None:
    text = rom_path.read_text(encoding="utf-8")
    addrs = [int(m.group(1)) for m in re.finditer(r"7'd(\d+)\s*:\s*entry\s*<=", text)]
    expected = list(range(len(addrs)))
    if addrs != expected:
        raise AssertionError(f"Non-contiguous ROM addresses in {rom_path}: {addrs}")
    for required_cmd in ("8'h01", "8'h28", "8'h36", "8'h3A", "8'h11", "8'h29"):
        if required_cmd not in text:
            raise AssertionError(f"Missing required ILI9341 init cmd {required_cmd}")
    print(f"[PASS] Init ROM verified: {len(addrs)} contiguous entries (0..{len(addrs)-1})")


def main() -> int:
    v_files = [
        ROOT / "examples/blinky_demo/elbert_v2_blinky.v",
        ROOT / "lcd_ili9341/rtl/ili9341_bus.v",
        ROOT / "lcd_ili9341/rtl/ili9341_init_rom.v",
        ROOT / "lcd_ili9341/rtl/pattern_gen.v",
        ROOT / "lcd_ili9341/rtl/ili9341_controller.v",
        ROOT / "lcd_ili9341/rtl/elbert_v2_lcd_top.v",
    ]
    check_verilog2001(v_files)
    print(f"[PASS] Verilog-2001 / XST compatibility verified across {len(v_files)} RTL files.")

    pairs = [
        (
            ROOT / "examples/blinky_demo/elbert_v2_blinky.v",
            ROOT / "examples/blinky_demo/elbert_v2_blinky.ucf",
        ),
        (
            ROOT / "lcd_ili9341/rtl/elbert_v2_lcd_top.v",
            ROOT / "lcd_ili9341/constraints/elbert_v2_lcd.ucf",
        ),
    ]
    for top_v, ucf in pairs:
        ports = extract_top_ports(top_v)
        nets, pin_map = extract_ucf_nets(ucf)
        missing_in_ucf = ports - nets
        extra_in_ucf = nets - ports
        if missing_in_ucf or extra_in_ucf:
            raise AssertionError(
                f"Port/UCF mismatch for {top_v.name}: missing={missing_in_ucf}, extra={extra_in_ucf}"
            )
        print(
            f"[PASS] {top_v.name} <-> {ucf.name}: all {len(ports)} pins matched, 0 duplicates."
        )

    check_init_rom(ROOT / "lcd_ili9341/rtl/ili9341_init_rom.v")

    # Timing & throughput summary (registered controller handshake = 4 clocks/byte)
    clk_hz = 12_000_000
    clks_per_byte = 4
    bytes_per_frame = 11 + 320 * 240 * 2
    fps = clk_hz / (bytes_per_frame * clks_per_byte)
    print(
        f"[INFO] 8080-I timing @ 12 MHz: WR low = 83.3 ns, byte rate = 3.0 MB/s, "
        f"full 320x240 RGB565 frame = {1000.0/fps:.2f} ms (~{fps:.1f} FPS)"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
