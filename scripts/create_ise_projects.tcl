# Generates Xilinx ISE 14.7 Project Navigator (.xise) projects for both designs
# with Spartan-3A XC3S50A-4TQ144 and Binary Configuration File (.bin) enabled.

set root [file normalize [file join [file dirname [info script]] ..]]

# --- 1. Starter Blinky Project ---
set blinky_dir [file join $root examples blinky_demo]
cd $blinky_dir
if {[file exists elbert_v2_blinky.xise]} { file delete -force elbert_v2_blinky.xise }
project new elbert_v2_blinky.xise
project set family "Spartan3A and Spartan3AN"
project set device xc3s50a
project set package tq144
project set speed -4
project set top_level_module_type HDL
xfile add elbert_v2_blinky.v
xfile add elbert_v2_blinky.ucf
xfile add tb_elbert_v2_blinky.v -view Simulation
project set top elbert_v2_blinky
project set "Create Binary Configuration File" true -process "Generate Programming File"
project close
puts "CREATED: [file join $blinky_dir elbert_v2_blinky.xise]"

# --- 2. Elecrow 2.8" ILI9341 Parallel LCD Project ---
set lcd_dir [file join $root lcd_ili9341]
cd $lcd_dir
if {[file exists elbert_v2_lcd.xise]} { file delete -force elbert_v2_lcd.xise }
project new elbert_v2_lcd.xise
project set family "Spartan3A and Spartan3AN"
project set device xc3s50a
project set package tq144
project set speed -4
project set top_level_module_type HDL
xfile add rtl/ili9341_bus.v
xfile add rtl/ili9341_init_rom.v
xfile add rtl/pattern_gen.v
xfile add rtl/ili9341_controller.v
xfile add rtl/elbert_v2_lcd_top.v
xfile add constraints/elbert_v2_lcd.ucf
xfile add sim/tb_elbert_v2_lcd.v -view Simulation
project set top elbert_v2_lcd_top
project set "Create Binary Configuration File" true -process "Generate Programming File"
project close
puts "CREATED: [file join $lcd_dir elbert_v2_lcd.xise]"
