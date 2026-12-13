#!/bin/sh
# Read-only RNS850 Bluetooth runtime inventory.
# Does not open the UART for data, write reset registers, or change termios.
set +e
echo "=== RNS850 Bluetooth runtime probe ==="
echo "date: $(date 2>/dev/null)"
echo
echo "=== Bluetooth/PSS processes ==="
pidin ar 2>/dev/null | grep -Ei 'PSSBSSProcess|io-fs-media|mediabt|btmedia|bluetooth' || true
echo
echo "=== Bluetooth serial node ==="
ls -l /dev/serfpga1 /dev/serfpga2 /dev/serfpga3 2>&1
echo
echo "=== Current serfpga1 termios (read-only query) ==="
stty < /dev/serfpga1 2>&1
echo
echo "=== Reset node metadata (no write) ==="
ls -l /dev/sysregs/BtReset 2>&1
echo
echo "=== PSS Bluetooth configuration ==="
for f in /usr/data/pss.cfg /mnt/efs-system/pss/pssbss/usr/data/pss.cfg /HBpersistence/pss.cfg; do
    if [ -r "$f" ]; then
        echo "--- $f"
        grep -E 'Bluetooth\.(UART_DEV|UART_BAUDRATE|UART_RESET_DEV|UART_RESET_ACTIVE|UART_RESET_INACTIVE|Services)' "$f"
    fi
done
echo
echo "=== End probe ==="
