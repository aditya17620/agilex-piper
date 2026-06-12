#!/bin/bash
# =============================================================================
# host_can_setup.sh — run on the HOST before starting the container.
#
# Sets up the AgileX-supplied USB-to-CAN adapter at 1 Mbps as `can0`.
# The container (with --network host) will then see the same can0.
#
# If you prefer the container to bring up CAN itself, you can skip this and
# rely on the entrypoint (requires --privileged).
# =============================================================================
set -e

CAN_IFACE="${CAN_IFACE:-can0}"
CAN_BITRATE="${CAN_BITRATE:-1000000}"

# Ensure modules are loaded (gs_usb is the driver for the Agilex adapter)
sudo modprobe can          || true
sudo modprobe can_raw      || true
sudo modprobe gs_usb       || true

if ! ip link show "${CAN_IFACE}" >/dev/null 2>&1; then
    echo "ERROR: ${CAN_IFACE} not found. Is the USB-CAN adapter plugged in?"
    echo "Run: lsusb   # look for a CAN device"
    echo "Run: dmesg | tail -30   # look for gs_usb messages"
    exit 1
fi

sudo ip link set "${CAN_IFACE}" down 2>/dev/null || true
sudo ip link set "${CAN_IFACE}" up type can bitrate "${CAN_BITRATE}"

echo "[host] ${CAN_IFACE} is UP @ ${CAN_BITRATE} bps"
ip -details link show "${CAN_IFACE}"
