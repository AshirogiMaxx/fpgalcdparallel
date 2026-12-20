#!/usr/bin/env bash
# ==============================================================================
# Xilinx ISE 14.7 Command-Line Bitstream Builder (Linux / WSL / Docker)
# Target FPGA: xc3s50a-4-tq144 (Numato Elbert V2)
#
# Usage:
#   ./scripts/build_ise.sh blinky
#   ./scripts/build_ise.sh lcd
# ==============================================================================
set -euo pipefail

TARGET="${1:-lcd}"
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PART="xc3s50a-4-tq144"

if ! command -v xst >/dev/null 2>&1; then
    if [ -f "/opt/Xilinx/14.7/ISE_DS/settings64.sh" ]; then
        # shellcheck disable=SC1091
        source /opt/Xilinx/14.7/ISE_DS/settings64.sh
    else
        echo "[ERROR] Xilinx ISE 14.7 (xst) not found in PATH or /opt/Xilinx/14.7/ISE_DS/"
        exit 1
    fi
fi

case "$TARGET" in
    blinky)
        TOP="elbert_v2_blinky"
        UCF="$ROOT_DIR/examples/blinky_demo/elbert_v2_blinky.ucf"
        BUILD_DIR="$ROOT_DIR/build/blinky_demo"
        PRJ_FILES=(
            "$ROOT_DIR/examples/blinky_demo/elbert_v2_blinky.v"
        )
        ;;
    lcd)
        TOP="elbert_v2_lcd_top"
        UCF="$ROOT_DIR/lcd_ili9341/constraints/elbert_v2_lcd.ucf"
        BUILD_DIR="$ROOT_DIR/build/lcd_ili9341"
        PRJ_FILES=(
            "$ROOT_DIR/lcd_ili9341/rtl/ili9341_bus.v"
            "$ROOT_DIR/lcd_ili9341/rtl/ili9341_init_rom.v"
            "$ROOT_DIR/lcd_ili9341/rtl/pattern_gen.v"
            "$ROOT_DIR/lcd_ili9341/rtl/ili9341_controller.v"
            "$ROOT_DIR/lcd_ili9341/rtl/elbert_v2_lcd_top.v"
        )
        ;;
    *)
        echo "[ERROR] Unknown target '$TARGET'. Use 'blinky' or 'lcd'."
        exit 1
        ;;
esac

mkdir -p "$BUILD_DIR"
cd "$BUILD_DIR"

: > "${TOP}.prj"
for f in "${PRJ_FILES[@]}"; do
    echo "verilog work \"$f\"" >> "${TOP}.prj"
done

cat > "${TOP}.xst" <<EOF
run
-ifn ${TOP}.prj
-ifmt mixed
-ofn ${TOP}
-ofmt NGC
-p ${PART}
-top ${TOP}
-opt_mode Speed
-opt_level 1
EOF

echo "[1/5] Running XST synthesis..."
xst -ifn "${TOP}.xst" -ofn "${TOP}.syr"

echo "[2/5] Running NGDBUILD..."
ngdbuild -p "$PART" -uc "$UCF" "${TOP}.ngc" "${TOP}.ngd"

echo "[3/5] Running MAP..."
map -p "$PART" -cm area -ir off -pr off -c 100 -o "${TOP}_map.ncd" "${TOP}.ngd" "${TOP}.pcf"

echo "[4/5] Running PAR and TRCE..."
par -w -ol high "${TOP}_map.ncd" "${TOP}.ncd" "${TOP}.pcf"
trce -v 3 -s 4 -n 3 -fastpaths -xml "${TOP}.twx" "${TOP}.ncd" -o "${TOP}.twr" "${TOP}.pcf"

echo "[5/5] Running BITGEN (generating .bit and .bin)..."
bitgen -w -g Binary:Yes -g StartupClk:Cclk "${TOP}.ncd" "${TOP}.bit" "${TOP}.pcf"

echo ""
echo "=============================================================================="
echo "BUILD SUCCEEDED!"
echo "  BIT file: ${BUILD_DIR}/${TOP}.bit"
echo "  BIN file: ${BUILD_DIR}/${TOP}.bin   <-- Flash this file to Elbert V2!"
echo "=============================================================================="
