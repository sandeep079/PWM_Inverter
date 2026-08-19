# PWM_INVERTER

STM32 firmware for generating complementary PWM signals (with configurable dead time) for a 3-phase grid-tied inverter half-bridge leg, developed as part of a Bachelor's capstone project: *Adaptive Model Predictive Control for Grid-Tied Inverters with LCL Filter*.

## Hardware

- **Board:** NUCLEO-F767ZI
- **MCU:** STM32F767ZITx (Cortex-M7, LQFP144)
- **Debugger:** Onboard ST-LINK/V2-1 (no external probe needed)

## Toolchain

- **Build system:** CMake + Ninja
- **Compiler:** `arm-none-eabi-gcc` (GNU Arm Embedded Toolchain)
- **Code generation:** STM32CubeMX (`PWM_INVERTER.ioc`)
- **Flashing:** `st-flash` (stlink-tools)
- **Debugging:** OpenOCD + GDB (`gdb-multiarch`)

## Building

```bash
chmod +x run.sh
./run.sh          # incremental build
./flash.sh
./run.sh clean    # full clean rebuild
```

Build artifacts (`.elf`, `.hex`, `.bin`) are generated in `build/`.

## Flashing

```bash
st-flash write build/PWM_INVERTER.bin 0x8000000
```

## Checking dead-time configuration

`check_deadtime.sh` connects to the running target via OpenOCD/GDB, reads the `TIM1->BDTR` register directly from silicon, and decodes the configured dead time in nanoseconds. Useful as a quick sanity check before physically probing the PWM outputs on an oscilloscope.

```bash
chmod +x check_deadtime.sh
./check_deadtime.sh
```

## PWM Configuration

- **Timer:** TIM1, Channel 1 / Channel 1N (complementary PWM)
- **Counter Period (ARR):** 65535
- **Prescaler:** 0
- **Dead Time (DTG):** 20 (~93 ns at 216 MHz timer clock)

## Notes

- HSE is supplied via the ST-LINK's MCO output (BYPASS mode) — there is no crystal populated at X3 on this board by default.
- HSE Startup Timeout is increased from the CubeMX default to accommodate MCO stabilization delay at power-on.

## Regenerating code

If you modify the `.ioc` file in STM32CubeMX, ensure the **Toolchain/IDE** project setting remains set to `CMake` before regenerating, and re-verify `CMakeLists.txt`'s `LINKER_SCRIPT` filename matches the generated `.ld` file.
