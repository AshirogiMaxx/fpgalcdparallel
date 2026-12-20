@echo off
setlocal enabledelayedexpansion

REM ============================================================================
REM Xilinx ISE 14.7 Command-Line Bitstream Builder for Numato Elbert V2
REM Target FPGA: xc3s50a-4-tq144
REM
REM Usage:
REM   scripts\build_ise.bat blinky
REM   scripts\build_ise.bat lcd
REM
REM Prerequisites:
REM   Xilinx ISE 14.7 installed (default: C:\Xilinx\14.7\ISE_DS\settings64.bat)
REM   Override path by setting ISE_SETTINGS before calling this script.
REM ============================================================================

set "TARGET=%~1"
if "%TARGET%"=="" set "TARGET=lcd"

set "ROOT_DIR=%~dp0.."
pushd "%ROOT_DIR%"

if not defined ISE_SETTINGS (
    if exist "C:\Xilinx\14.7\ISE_DS\settings64.bat" (
        set "ISE_SETTINGS=C:\Xilinx\14.7\ISE_DS\settings64.bat"
    ) else if exist "C:\Xilinx\14.7\ISE_DS\settings32.bat" (
        set "ISE_SETTINGS=C:\Xilinx\14.7\ISE_DS\settings32.bat"
    )
)

where xst >nul 2>&1
if errorlevel 1 (
    if defined ISE_SETTINGS (
        echo [INFO] Loading Xilinx ISE environment from "%ISE_SETTINGS%"...
        call "%ISE_SETTINGS%"
    ) else (
        echo [ERROR] Xilinx ISE 14.7 was not found in PATH or C:\Xilinx\14.7\ISE_DS\
        echo         Please install Xilinx ISE 14.7 and see README.md for setup steps.
        popd
        exit /b 1
    )
)

set "PART=xc3s50a-4-tq144"

if /I "%TARGET%"=="blinky" (
    set "TOP=elbert_v2_blinky"
    set "UCF=%ROOT_DIR%\examples\blinky_demo\elbert_v2_blinky.ucf"
    set "BUILD_DIR=%ROOT_DIR%\build\blinky_demo"
) else if /I "%TARGET%"=="lcd" (
    set "TOP=elbert_v2_lcd_top"
    set "UCF=%ROOT_DIR%\lcd_ili9341\constraints\elbert_v2_lcd.ucf"
    set "BUILD_DIR=%ROOT_DIR%\build\lcd_ili9341"
) else (
    echo [ERROR] Unknown target "%TARGET%". Use "blinky" or "lcd".
    popd
    exit /b 1
)

if not exist "%BUILD_DIR%" mkdir "%BUILD_DIR%"
pushd "%BUILD_DIR%"

echo [1/6] Generating XST project and script for %TOP% (%PART%)...
if /I "%TARGET%"=="blinky" (
    (
        echo verilog work "%ROOT_DIR%\examples\blinky_demo\elbert_v2_blinky.v"
    ) > "%TOP%.prj"
) else (
    (
        echo verilog work "%ROOT_DIR%\lcd_ili9341\rtl\ili9341_bus.v"
        echo verilog work "%ROOT_DIR%\lcd_ili9341\rtl\ili9341_init_rom.v"
        echo verilog work "%ROOT_DIR%\lcd_ili9341\rtl\pattern_gen.v"
        echo verilog work "%ROOT_DIR%\lcd_ili9341\rtl\ili9341_controller.v"
        echo verilog work "%ROOT_DIR%\lcd_ili9341\rtl\elbert_v2_lcd_top.v"
    ) > "%TOP%.prj"
)

(
    echo run
    echo -ifn %TOP%.prj
    echo -ifmt mixed
    echo -ofn %TOP%
    echo -ofmt NGC
    echo -p %PART%
    echo -top %TOP%
    echo -opt_mode Speed
    echo -opt_level 1
) > "%TOP%.xst"

echo [2/6] Running XST synthesis...
xst -ifn "%TOP%.xst" -ofn "%TOP%.syr"
if errorlevel 1 goto :fail

echo [3/6] Running NGDBUILD...
ngdbuild -p %PART% -uc "%UCF%" "%TOP%.ngc" "%TOP%.ngd"
if errorlevel 1 goto :fail

echo [4/6] Running MAP...
map -p %PART% -cm area -ir off -pr off -c 100 -o "%TOP%_map.ncd" "%TOP%.ngd" "%TOP%.pcf"
if errorlevel 1 goto :fail

echo [5/6] Running PAR and Timing Analysis (TRCE)...
par -w -ol high "%TOP%_map.ncd" "%TOP%.ncd" "%TOP%.pcf"
if errorlevel 1 goto :fail
trce -v 3 -s 4 -n 3 -fastpaths -xml "%TOP%.twx" "%TOP%.ncd" -o "%TOP%.twr" "%TOP%.pcf"
if errorlevel 1 goto :fail

echo [6/6] Running BITGEN (generating .bit AND .bin for Elbert V2)...
bitgen -w -g Binary:Yes -g StartupClk:Cclk "%TOP%.ncd" "%TOP%.bit" "%TOP%.pcf"
if errorlevel 1 goto :fail

echo.
echo ============================================================================
echo BUILD SUCCEEDED!
echo   BIT file: %BUILD_DIR%\%TOP%.bit
echo   BIN file: %BUILD_DIR%\%TOP%.bin   ^<-- Flash this file to Elbert V2!
echo ============================================================================
popd
popd
exit /b 0

:fail
echo.
echo [ERROR] Build failed. Check the log files in %BUILD_DIR%.
popd
popd
exit /b 1
