# Hardware Wiring & Architecture Guide: Elbert V2 ↔ Elecrow 2.8" ILI9341 LCD

> **Full Vector Schematic:** Open [wiring_schematic.svg](wiring_schematic.svg) in any web browser (Chrome, Edge, Firefox) or VS Code for the zoomable, color-coded hardware schematic, physical 2×6 header footprints, and 8080-I timing diagram.

---

## 1. High-Level System Block Diagram

```mermaid
flowchart LR
    subgraph EV2["Numato Elbert V2 (Spartan-3A XC3S50A-4TQ144C · 3.3V)"]
        CLK["12 MHz Osc<br/>(P129)"] --> CTRL
        SW1["SW1 Reset<br/>(P80, PULLUP)"] --> CTRL
        DIP["DIP SW 1..3<br/>(P58..P60)"] --> PGEN["pattern_gen<br/>320x240 RGB565<br/>8 Live Patterns"]
        ROM["ili9341_init_rom<br/>87-Entry BRAM ROM"] --> CTRL["ili9341_controller<br/>HW Reset → Init → Frame Loop"]
        PGEN --> CTRL
        CTRL --> LED["Status LEDs D1..D8<br/>(P55..P46)"]
        CTRL --> BUS["ili9341_bus<br/>8080-I 8-Bit Writer<br/>lcd_rd_n = 1'b1"]
        BUS --> P1["Header P1<br/>Pins 1..8 (D0..D7)<br/>Pins 9..10 (GND)"]
        BUS --> P2["Header P2<br/>Pins 1..5 (CS,RS,WR,RD,RST)<br/>Pins 9..10 (GND)"]
    end

    PSU["External +5V Supply<br/>(USB 5V / Bench PSU)"]

    subgraph LCD["Elecrow 2.8&quot; 320x240 ILI9341 Shield"]
        LVL["Onboard 74HC245<br/>Level Shifters<br/>(3.3V & 5V safe)"]
        LDO["5V → 3.3V LDO<br/>& LED Backlight"]
        DRV["ILI9341 Controller<br/>320x240 65K Color TFT"]
        LVL --> DRV
        LDO --> DRV
    end

    P1 -- "8-bit Data (LCD_D0..D7)" --> LVL
    P2 -- "CS, RS, WR, RD=HIGH, RST" --> LVL
    P1 -. "Common GND" .-> LDO
    PSU -- "+5V (Shield 5V pin ONLY)" --> LDO
    PSU -. "Common GND" .-> P1
```

---

## 2. Physical Top-Down Pin Map of Elbert V2 Headers P1 & P2

Hold your **Numato Elbert V2** looking straight down at the 2×6 pin headers (**P1** and **P2**).
- **Pin 1** is marked by the **square solder pad / `1` silkscreen** (odd pins down the left column, even pins down the right column).
- **Pins 9 & 10** are **GND**.
- **Pins 11 & 12** are **+3.3V (`VCCAUX`)** — **do NOT connect 5V to pins 11 or 12!**

```text
   HEADER P1 (8-Bit Data Bus)                  HEADER P2 (Control Signals)
  ┌──────────────────────────┐                ┌──────────────────────────┐
  │ Pin 1 (P31) [■] [o] Pin 2 (P32) │         │ Pin 1 (P10) [■] [o] Pin 2 (P11) │
  │    LCD_D0           LCD_D1      │         │    LCD_CS           LCD_RS/CD   │
  │ Pin 3 (P28) [o] [o] Pin 4 (P30) │         │ Pin 3 (P7)  [o] [o] Pin 4 (P8)  │
  │    LCD_D2           LCD_D3      │         │    LCD_WR           LCD_RD(HI)  │
  │ Pin 5 (P27) [o] [o] Pin 6 (P29) │         │ Pin 5 (P3)  [o] [o] Pin 6 (P5)  │
  │    LCD_D4           LCD_D5      │         │    LCD_RST          (unused)    │
  │ Pin 7 (P24) [o] [o] Pin 8 (P25) │         │ Pin 7 (P4)  [o] [o] Pin 8 (P6)  │
  │    LCD_D6           LCD_D7      │         │    (unused)         (unused)    │
  │ Pin 9 (GND) [o] [o] Pin 10(GND) │         │ Pin 9 (GND) [o] [o] Pin 10(GND) │
  │ Pin 11(3V3) [o] [o] Pin 12(3V3) │         │ Pin 11(3V3) [o] [o] Pin 12(3V3) │
  └──────────────────────────┘                └──────────────────────────┘
```

---

## 3. Complete 15-Wire Jumper Checklist (Female-to-Female Dupont Wires)

> **Important:** Always read the **white silkscreen labels printed on the back of your Elecrow shield** (`LCD_D0`..`LCD_D7`, `LCD_CS`, `LCD_RS` or `LCD_CD`, `LCD_WR`, `LCD_RD`, `LCD_RST`, `5V`, `GND`) when plugging in wires.

| # | Suggested Wire Color | Elbert V2 Header Pin | FPGA Pin | Signal Name | Elecrow Shield Silkscreen | Typical Mega Shield Pos. |
| :-: | :--- | :---: | :---: | :--- | :--- | :--- |
| 1 | Brown | **P1 Pin 1** | `P31` | `lcd_d[0]` | **`LCD_D0`** | D22 *(or D8 on Uno-style)* |
| 2 | Red | **P1 Pin 2** | `P32` | `lcd_d[1]` | **`LCD_D1`** | D23 *(or D9)* |
| 3 | Orange | **P1 Pin 3** | `P28` | `lcd_d[2]` | **`LCD_D2`** | D24 *(or D2)* |
| 4 | Yellow | **P1 Pin 4** | `P30` | `lcd_d[3]` | **`LCD_D3`** | D25 *(or D3)* |
| 5 | Green | **P1 Pin 5** | `P27` | `lcd_d[4]` | **`LCD_D4`** | D26 *(or D4)* |
| 6 | Blue | **P1 Pin 6** | `P29` | `lcd_d[5]` | **`LCD_D5`** | D27 *(or D5)* |
| 7 | Purple | **P1 Pin 7** | `P24` | `lcd_d[6]` | **`LCD_D6`** | D28 *(or D6)* |
| 8 | Gray | **P1 Pin 8** | `P25` | `lcd_d[7]` | **`LCD_D7`** | D29 *(or D7)* |
| 9 | Cyan | **P2 Pin 1** | `P10` | `lcd_cs_n` | **`LCD_CS`** | A3 |
| 10 | Amber/Yellow | **P2 Pin 2** | `P11` | `lcd_rs` | **`LCD_RS`** *(or `LCD_CD`)* | A2 |
| 11 | Pink/Magenta | **P2 Pin 3** | `P7` | `lcd_wr_n` | **`LCD_WR`** | A1 |
| 12 | Green/Teal | **P2 Pin 4** | `P8` | `lcd_rd_n` | **`LCD_RD`** *(held HIGH)* | A0 |
| 13 | White | **P2 Pin 5** | `P3` | `lcd_rst_n` | **`LCD_RST`** | A4 *(or RST)* |
| 14 | **Black** | **P1 Pin 9** *(or P2 Pin 9)* | `GND` | **Common Ground** | **`GND`** *(+ Ext 5V GND)* | GND |
| 15 | **Red (Power)** | *(External +5V source)* | — | **+5V Power** | **`5V`** | 5V |

### Pins to Leave Unconnected (NC)
- MicroSD pins (`SD_CS`, `SD_DI`, `SD_DO`, `SD_SCK`)
- Touch pins (`T_CLK`, `T_CS`, `T_DIN`, `T_DO`, `T_IRQ`)
- Elbert V2 P1/P2 pins 11 & 12 (`+3.3V`) — leave unconnected unless your shield specifically requires an external `3V3` logic reference.

---

## 4. Electrical & Power Safety Rules

1. **Common Ground First:** Always tie Elbert V2 `GND`, Elecrow Shield `GND`, and your external 5V power supply `GND` together. Without a common ground, the parallel data/strobe signals will float and the screen will stay white.
2. **Why `LCD_RD` is Driven HIGH (`3.3V`) by the FPGA:** The Elecrow shield has onboard 5V/3.3V level shifters (`74HC245`). Keeping `LCD_RD = 1` guarantees strictly **unidirectional** FPGA → LCD writes, so the shield can never drive a 5V signal back into the 3.3V Spartan-3A FPGA pins.
3. **5V Power Supply:** The Elecrow shield's onboard 5V→3.3V LDO and white LED backlight expect **5V** on the shield's `5V` pin (drawing ~80–150 mA). You can supply this from a USB 5V breakout, bench supply, or an Arduino 5V rail (sharing `GND` with Elbert V2). **Never connect 5V to Elbert V2 header pins 11–12**, which are 3.3V rails!
4. **Keep Wires Short:** Use standard 10–20 cm Dupont wires so the 4 MHz write strobes (`83.3 ns` pulse width) remain crisp with minimal crosstalk.

---

## 5. Step-by-Step Bring-Up Test

1. Wire **GND**, the **8 data lines (P1.1–P1.8)**, and the **5 control lines (P2.1–P2.5)** while power is OFF.
2. Connect your **Elbert V2 USB cable** (it already has `elbert_v2_lcd_top.bin` flashed in SPI flash) and apply **+5V** to the Elecrow shield's `5V` pin.
3. Press **SW1** on the Elbert V2 to trigger a fresh hardware reset & ILI9341 initialization.
4. Confirm on the Elbert V2 LEDs:
   - `D1` blinks at ~1 Hz (clock alive)
   - `D2` is solid ON (init sequence complete)
   - `D3` flickers fast (~19.5 Hz full-screen refresh)
   - `D7` & `D8` are both ON (streaming pixels)
5. Toggle **DIP Switches 1, 2, 3** on the Elbert V2 to switch live between all **8 patterns** (SMPTE color bars, animated rainbow stripes, checkerboard, RGB gradient, Red, Green, Blue, White)!
