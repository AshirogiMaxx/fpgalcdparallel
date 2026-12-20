"""Non-destructive probe for a connected Numato Lab Elbert V2 FPGA board.

Auto-detects the Elbert V2 USB serial port (VID 0x2A19, PID 0x1000), reads the
onboard SPI Flash JEDEC ID (command 0x9F) without modifying flash contents, and
releases CS/PROGB cleanly so the FPGA stays booted.
"""

import sys
from pathlib import Path
import serial.tools.list_ports

sys.path.insert(0, str(Path(__file__).resolve().parent))
import elbertconfig  # noqa: E402

KNOWN_FLASH_IDS = {
    0x152020: "Micron/ST M25P16 (16 Mbit) — natively supported by elbertconfig.py",
    0x1540EF: "Winbond W25Q16 (16 Mbit)",
    0x1520C2: "Macronix MX25L1606E (16 Mbit)",
    0x15BA20: "Micron N25Q016A (16 Mbit)",
    0x114020: "Micron M45PE10",
}


def find_elbert_port() -> str | None:
    for p in serial.tools.list_ports.comports():
        if p.vid == 0x2A19 and p.pid == 0x1000:
            return p.device
    return None


def main() -> int:
    port = sys.argv[1] if len(sys.argv) > 1 else find_elbert_port()
    if not port:
        print("[ERROR] No Numato Elbert V2 (VID:2A19 PID:1000) found.")
        print("Available COM ports:")
        for p in serial.tools.list_ports.comports():
            print(f"  - {p.device}: {p.description} ({p.hwid})")
        return 1

    print(f"[INFO] Found Numato Elbert V2 on {port}")
    dl = elbertconfig.ElbertConfigDownloader(port)
    try:
        # Hold FPGA in reset briefly while reading SPI flash JEDEC ID
        dl.SpiSetIoDirection(elbertconfig.CONFIG_IO_PIN_PROGB, elbertconfig.IO_DIRECTION_OUT)
        dl.SpiSetIoValue(elbertconfig.CONFIG_IO_PIN_PROGB, 0)
        dl.SpiOpen()

        flash_id = dl.FlashReadID9Fh()
        if flash_id is None:
            print("[ERROR] Failed to read SPI Flash JEDEC ID.")
            return 1

        desc = KNOWN_FLASH_IDS.get(flash_id, "Other SPI Flash (JEDEC 9Fh)")
        print(f"[PASS] SPI Flash JEDEC ID = 0x{flash_id:06X} ({desc})")
    finally:
        # Release SPI CS and PROGB so FPGA boots normally
        dl.SpiSetIoDirection(elbertconfig.CONFIG_IO_PIN_CS, elbertconfig.IO_DIRECTION_IN)
        dl.SpiSetIoValue(elbertconfig.CONFIG_IO_PIN_PROGB, 1)
        dl.SpiClose()

    print("[PASS] Board communication verified and FPGA released cleanly.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
