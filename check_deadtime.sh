#!/usr/bin/env bash
# check_deadtime.sh — reinitialize debug session and verify TIM1 BDTR (dead time)
# Usage: ./check_deadtime.sh
#
# What it does:
#   1. Kills any stale/stuck OpenOCD processes (fixes "port already in use")
#   2. Starts a fresh OpenOCD session in the background
#   3. Connects GDB, resets the target, lets it run briefly, halts it
#   4. Reads TIM1->BDTR directly from silicon and decodes MOE + DTG
#   5. Cleans up (kills OpenOCD) when done

set -e

ELF_PATH="build/PWM_INVERTER"     # change if your project/target name differs
TIM1_BASE=0x40010000
BDTR_OFFSET=0x44
TIMER_CLOCK_HZ=216000000          # change if your TIM1 clock differs

echo "==> Killing any stale OpenOCD sessions"
pkill -9 -f openocd 2>/dev/null || true
sleep 1

echo "==> Starting fresh OpenOCD session"
openocd -f interface/stlink.cfg -f target/stm32f7x.cfg > /tmp/openocd_log.txt 2>&1 &
OPENOCD_PID=$!

# Wait for OpenOCD to be ready (look for the gdb server line in its log)
echo "==> Waiting for OpenOCD to be ready..."
for i in $(seq 1 20); do
    if grep -q "Listening on port 3333" /tmp/openocd_log.txt 2>/dev/null; then
        break
    fi
    sleep 0.5
done

if ! grep -q "Listening on port 3333" /tmp/openocd_log.txt 2>/dev/null; then
    echo "!! OpenOCD did not start correctly. Log:"
    cat /tmp/openocd_log.txt
    kill -9 "${OPENOCD_PID}" 2>/dev/null || true
    exit 1
fi

echo "==> OpenOCD ready (pid ${OPENOCD_PID}). Connecting GDB..."

# Run GDB in batch mode: connect, reset+run, wait, halt, read BDTR, quit
GDB_OUTPUT=$(gdb-multiarch -q --batch \
    -ex "target extended-remote localhost:3333" \
    -ex "monitor reset run" \
    -ex "shell sleep 2" \
    -ex "monitor halt" \
    -ex "print/x *(uint32_t*)(${TIM1_BASE} + ${BDTR_OFFSET})" \
    "${ELF_PATH}" 2>&1)

echo "==> Raw GDB output:"
echo "${GDB_OUTPUT}"
echo ""

echo "==> Stopping OpenOCD"
kill -9 "${OPENOCD_PID}" 2>/dev/null || true

# Extract the hex value (line like: $1 = 0x200a014)
HEX_VAL=$(echo "${GDB_OUTPUT}" | grep -oP '\$\d+\s*=\s*\K0x[0-9a-fA-F]+' | tail -1)

if [[ -z "${HEX_VAL}" ]]; then
    echo "!! Could not read BDTR value. Check GDB output above for errors."
    exit 1
fi

VAL_DEC=$((HEX_VAL))
MOE=$(( (VAL_DEC >> 15) & 1 ))
DTG=$(( VAL_DEC & 0xFF ))

echo "=========================================="
echo " TIM1->BDTR = ${HEX_VAL}"
echo " MOE (Main Output Enable) = ${MOE}  $( [[ $MOE -eq 1 ]] && echo '(OK - outputs enabled)' || echo '(WARNING - outputs disabled!)' )"
echo " DTG (raw)                = ${DTG}"

# Decode DTG into nanoseconds per RM0385 formula
TDTS_NS=$(echo "scale=6; 1000000000 / ${TIMER_CLOCK_HZ}" | bc)

if [[ $DTG -lt 128 ]]; then
    DT_NS=$(echo "scale=2; ${DTG} * ${TDTS_NS}" | bc)
elif [[ $DTG -lt 192 ]]; then
    DT_NS=$(echo "scale=2; (64 + (${DTG} & 0x3F)) * 2 * ${TDTS_NS}" | bc)
elif [[ $DTG -lt 224 ]]; then
    DT_NS=$(echo "scale=2; (32 + (${DTG} & 0x1F)) * 8 * ${TDTS_NS}" | bc)
else
    DT_NS=$(echo "scale=2; (32 + (${DTG} & 0x1F)) * 16 * ${TDTS_NS}" | bc)
fi

echo " Expected Dead Time       = ${DT_NS} ns"
echo "=========================================="