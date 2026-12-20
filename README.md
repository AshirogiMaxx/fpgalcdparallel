# Numato Elbert V2 (Spartan-3A) — Setup, Starter Example & Elecrow 2.8" ILI9341 Parallel LCD Firmware

This workspace contains:
1. **PC Setup Guide** for programming the **Numato Lab Elbert V2** (`XC3S50A-4TQ144C`) on Windows 10/11.
2. **Starter Program Example** (`examples/blinky_demo/`) — 8-LED counter + DIP switch mirror + push-button reset to verify your toolchain and USB programmer.
3. **ILI9341 8-Bit Parallel TFT LCD Firmware** (`lcd_ili9341/`) — Full Verilog-2001 RTL controller and test pattern generator for the **Elecrow 2.8" 320×240 ILI9341 Touch Display Shield** (~19.5 FPS at 12 MHz, zero Block RAM used).
4. **One-command Xilinx ISE 14.7 build scripts** (`scripts/build_ise.bat` for Windows, `scripts/build_ise.sh` for Linux/WSL/Docker) that output ready-to-flash `.bin` bitstreams.

---

## 1. Computer Setup (Windows 10 / 11)

> **Important:** The Elbert V2 uses a **Xilinx Spartan-3A (`XC3S50A-4TQ144C`)**.
> - **AMD/Xilinx Vivado does NOT support Spartan-3A.**
> - There is **no open-source bitstream generator** for Spartan-3A.
> - You must install **Xilinx ISE 14.7** (free WebPACK license) to synthesize and generate the `.bin` bitstream.

### Step 1: Install Xilinx ISE 14.7
Download **ISE Design Suite 14.7** from AMD's archive page (free AMD account required):  
<https://www.xilinx.com/support/download/index.html/content/xilinx/en/downloadNav/vivado-design-tools/archive-ise.html>

Choose **one** of these setup paths for Windows 10/11:

- **Option A — Native Windows ISE 14.7 (recommended for speed & CLI builds):**
  1. Download **ISE Design Suite 14.7 Full Product Installation (Windows)** (not the VM edition).
  2. Install **ISE WebPACK** to `C:\Xilinx\14.7`.
  3. **Windows 10/11 stability patch** (prevents GUI/file-dialog crashes):
     - In `C:\Xilinx\14.7\ISE_DS\ISE\lib\nt64\`:
       - Rename `libPortability.dll` → `libPortability.dll.orig`
       - Copy `libPortabilityNOSH.dll` → `libPortability.dll`
     - In `C:\Xilinx\14.7\ISE_DS\common\lib\nt64\`:
       - Copy `C:\Xilinx\14.7\ISE_DS\ISE\lib\nt64\libPortabilityNOSH.dll` → `libPortability.dll` (backing up the original first).
  4. Obtain a free **ISE WebPACK License** via Xilinx License Configuration Manager (or AMD Product Licensing page).

- **Option B — Linux ISE 14.7 inside WSL / Docker (you already have WSL & Docker installed):**
  1. Download **ISE 14.7 Linux 64-bit** tarball and install to `/opt/Xilinx/14.7` inside WSL2 (Ubuntu) or a Docker container.
  2. Build bitstreams with `./scripts/build_ise.sh blinky` or `./scripts/build_ise.sh lcd`.
  3. Flash the resulting `.bin` file from Windows over USB COM port.

- **Option C — AMD's ISE 14.7 Windows 10 Edition (VirtualBox VM):**
  - Uses an Oracle VirtualBox Linux VM managed by AMD's installer. Note that you can share this project folder into the VM and run `scripts/build_ise.sh` inside the VM.

### Step 2: Install Numato Elbert V2 USB Driver & Programmer
1. Visit the official documentation page:  
   <https://numato.com/docs/elbert-v2-spartan-3a-fpga-development-board/>
2. Download from the **Downloads** section:
   - **Elbert V2 USB Driver** (on Windows 10/11, the built-in `usbser.sys` CDC driver usually attaches automatically when you plug in the Mini-B USB cable; check **Device Manager → Ports (COM & LPT)** for a COM port such as `COM3`).
   - **Elbert V2 Configuration Tool** (Windows GUI flasher) **or** Numato's official Python script `elbertconfig.py` from <https://github.com/numato/samplecode> (under `FPGA/ElbertV2/tools/configuration/python/`).
3. If using Python to flash, install `pyserial`:
   ```powershell
   pip install pyserial
   ```

---

## 2. Building Bitstreams (`.bin`)

### Fast CLI Build (Recommended)
Once Xilinx ISE 14.7 is installed, open **Command Prompt** in this folder and run:

```bat
REM Build the starter LED/Switch demo:
scripts\build_ise.bat blinky

REM Build the Elecrow 2.8" ILI9341 LCD controller:
scripts\build_ise.bat lcd
```

*(On Linux/WSL/Docker, run `./scripts/build_ise.sh blinky` or `./scripts/build_ise.sh lcd`.)*

The ready-to-flash binary bitstreams are created at:
- `build\blinky_demo\elbert_v2_blinky.bin`
- `build\lcd_ili9341\elbert_v2_lcd_top.bin`

### Alternative: Building in Xilinx ISE Project Navigator (GUI)
1. **File → New Project** → Family: `Spartan3A and Spartan3AN`, Device: `XC3S50A`, Package: `TQ144`, Speed: `-4`.
2. Add the `.v` source file(s) and `.ucf` file for either `examples/blinky_demo` or `lcd_ili9341`.
3. **Important:** In the **Processes** pane, right-click **Generate Programming File → Process Properties → General Options**, and check **Create Binary Configuration File** (`-g Binary:Yes`).
4. Double-click **Generate Programming File** to produce the `.bin` file.

---

## 3. Flashing the Elbert V2 Board

1. Connect the Elbert V2 to your PC with a USB A-to-Mini-B cable (make sure the power jumper is set to **USB**).
2. Open **Elbert V2 Configuration Tool** (or run `python elbertconfig.py COMx build\...\*.bin`):
   - Select the Elbert V2 COM port.
   - Select the generated `.bin` file (NOT `.bit`!).
   - Click **Program** and wait for verification to complete.
3. The FPGA automatically boots your design immediately after flashing.

---

## 4. Starter Example: `examples/blinky_demo/`

- **Files:** `elbert_v2_blinky.v`, `elbert_v2_blinky.ucf`, `tb_elbert_v2_blinky.v`
- **Behavior:**
  - With **DIP Switch 8 OFF** (default): The 8 onboard LEDs count in binary at ~2 Hz (verifies 12 MHz clock + flashing).
  - With **DIP Switch 8 ON**: LEDs 0..7 directly mirror DIP Switches 1..8 (verifies switch inputs).
  - **Push Button SW1** (`P80`): Resets the counter.

---

## 5. Elecrow 2.8" 320×240 ILI9341 Parallel LCD Firmware (`lcd_ili9341/`)

### Hardware Architecture
- **Bus Interface:** 8-bit 8080-I parallel write-only (`LCD_D[7:0]`, `LCD_CS`, `LCD_RS`/`LCD_CD`, `LCD_WR`, `LCD_RD`, `LCD_RST`).
- **Timing @ 12 MHz:** 4 clocks per byte (83.3 ns `WR` low, 166.7 ns setup before rising edge, 83.3 ns hold) → **3 MB/s** → **~19.5 FPS** full 320×240 RGB565 refresh, conservative enough for Dupont jumper wires.
- **Write-Only Safety:** `LCD_RD` is permanently driven **HIGH (`3.3V`)** by the FPGA so the shield's level shifters never drive the data bus back toward the 3.3V Spartan-3A I/Os.
- **Resource Usage:** Pure LUT/FF design (zero Block RAM), fits comfortably inside the `XC3S50A` (704 slices).

### Wiring Table (Elbert V2 ↔ Elecrow 2.8" ILI9341 Shield)

> **Wiring Note:** Always match the **silkscreen labels printed on the back of your Elecrow shield** (`LCD_D0`..`LCD_D7`, `LCD_CS`, `LCD_RS`/`LCD_CD`, `LCD_WR`, `LCD_RD`, `LCD_RST`). Different Arduino shield revisions route these labels to either Mega pins `D22–D29` or Uno-compatible pins `D2–D9` / `A0–A4`, so follow the silkscreen text on your PCB.

#### Data Bus — Elbert V2 **Header P1**
| Elbert V2 Header P1 | Spartan-3A Pin | Verilog Signal | Elecrow Shield Pin |
| :---: | :---: | :--- | :--- |
| P1 Pin 1 | `P31` | `lcd_d[0]` | `LCD_D0` |
| P1 Pin 2 | `P32` | `lcd_d[1]` | `LCD_D1` |
| P1 Pin 3 | `P28` | `lcd_d[2]` | `LCD_D2` |
| P1 Pin 4 | `P30` | `lcd_d[3]` | `LCD_D3` |
| P1 Pin 5 | `P27` | `lcd_d[4]` | `LCD_D4` |
| P1 Pin 6 | `P29` | `lcd_d[5]` | `LCD_D5` |
| P1 Pin 7 | `P24` | `lcd_d[6]` | `LCD_D6` |
| P1 Pin 8 | `P25` | `lcd_d[7]` | `LCD_D7` |

#### Control Signals — Elbert V2 **Header P2**
| Elbert V2 Header P2 | Spartan-3A Pin | Verilog Signal | Elecrow Shield Pin |
| :---: | :---: | :--- | :--- |
| P2 Pin 1 | `P10` | `lcd_cs_n` | `LCD_CS` |
| P2 Pin 2 | `P11` | `lcd_rs` | `LCD_RS` (or `LCD_CD`) |
| P2 Pin 3 | `P7`  | `lcd_wr_n` | `LCD_WR` |
| P2 Pin 4 | `P8`  | `lcd_rd_n` | `LCD_RD` (held HIGH) |
| P2 Pin 5 | `P3`  | `lcd_rst_n` | `LCD_RST` |

#### Power & Ground (Read Carefully!)
| Connection | Details |
| :--- | :--- |
| **GND** | Connect **Elbert V2 P1 Pin 9/10 (GND)** to **Elecrow Shield `GND`** (common ground is mandatory!). |
| **5V Power** | The Elecrow shield has an onboard 5V→3.3V LDO regulator and LED backlight powered from its **`5V`** pin. Supply a clean **5V** source (e.g., external 5V supply or USB 5V breakout) to the shield's **`5V`** pin, sharing **GND** with Elbert V2. *(Elbert V2 expansion header pins 11/12 are **+3.3V**, not 5V — powering the shield's `5V` input from 3.3V may cause a dim/unstable display, though some shields also expose a `3V3` pin).* |
| **Logic Safety** | Because `LCD_RD` is held HIGH by the FPGA and the shield's onboard level shifters accept 3.3V logic highs (`VIH > 2.0V`), Elbert V2's 3.3V `LVCMOS33` outputs drive the shield cleanly without risking 5V back-driving into the FPGA. |

### Interactive Controls & Diagnostic LEDs

Use **Elbert V2 DIP Switches 1–3** (`P58, P59, P60`) to switch patterns live (Switch ON = `1`):

| DIP3 | DIP2 | DIP1 | Pattern |
| :---: | :---: | :---: | :--- |
| OFF | OFF | OFF | 8 vertical SMPTE-style color bars + 2 px white border |
| OFF | OFF | ON  | Animated scrolling rainbow stripes + moving white bar |
| OFF | ON  | OFF | 16×16 cyan/navy checkerboard + red border |
| OFF | ON  | ON  | Smooth RGB565 gradient |
| ON  | OFF | OFF | Solid Red (`0xF800`) |
| ON  | OFF | ON  | Solid Green (`0x07E0`) |
| ON  | ON  | OFF | Solid Blue (`0x001F`) |
| ON  | ON  | ON  | Solid White (`0xFFFF`) |

- **Push Button SW1 (`P80`)**: Hardware reset & re-initialize the LCD.
- **Onboard LEDs:**
  - `LED0` (`P55`): ~1 Hz heartbeat (confirms 12 MHz clock is running)
  - `LED1` (`P54`): Lit once ILI9341 initialization sequence finishes
  - `LED2` (`P51`): Toggles every completed frame (~19.5 Hz — flickers visibly when streaming)
  - `LED3..5`: Reflect active DIP switch pattern selection
  - `LED6..7`: Controller FSM phase (`01` = HW Reset, `10` = Init ROM, `11` = Streaming pixels)

### Troubleshooting
- **Backlight is OFF / Screen completely dark:** Check `5V` and `GND` power to the Elecrow shield.
- **Solid White Screen (never updates):**
  1. Check `LED1` (`P54`) on Elbert V2 — it should turn ON ~0.5 s after power-up.
  2. Double-check `LCD_CS`, `LCD_RS`, `LCD_WR`, `LCD_RST`, and common `GND`.
  3. Verify `LCD_D0`..`LCD_D7` wire order (swapping D0..D7 causes init commands to be ignored).
  4. Verify your shield is indeed the **8-bit parallel** ILI9341 variant (and not SPI-only).
- **Colors inverted (Red ↔ Blue) or image upside down:** Edit `MADCTL` (address `7'd37` in `lcd_ili9341/rtl/ili9341_init_rom.v`):
  - `8'h28` = Landscape, BGR=1 (default)
  - `8'h20` = Landscape, RGB=1 (swaps Red/Blue)
  - `8'hE8` = Landscape rotated 180°, BGR=1

---

## 6. Running the Static Verification Script

Before synthesizing in ISE 14.7, you can validate Verilog-2001/XST compatibility, port-to-UCF pin matching, and ROM integrity anytime with Python:

```powershell
python scripts\verify_rtl.py
```
