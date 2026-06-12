#!/bin/bash
# =============================================================================
# ros_entrypoint.sh — runs at container start.
#  1. Source ROS + workspace
#  2. If a CAN interface is mapped in (and not yet UP), configure it
#  3. Exec the user's command
# =============================================================================
set -e

# ---- Source ROS environments ------------------------------------------------
source "/opt/ros/${ROS_DISTRO}/setup.bash"
if [ -f /workspace/install/setup.bash ]; then
    source /workspace/install/setup.bash
fi

# ---- Configure CAN interface ------------------------------------------------
# Requires the container to run with --privileged or --cap-add=NET_ADMIN
# AND the host's CAN device to be available (USB passthrough or host network).
CAN_IFACE="${CAN_IFACE:-can0}"
CAN_BITRATE="${CAN_BITRATE:-1000000}"

if [ -e "/sys/class/net/${CAN_IFACE}" ]; then
    if ip link show "${CAN_IFACE}" 2>/dev/null | grep -q "state UP"; then
        echo "[entrypoint] ${CAN_IFACE} already UP — skipping configuration"
    else
        echo "[entrypoint] bringing up ${CAN_IFACE} @ ${CAN_BITRATE} bps"
        ip link set "${CAN_IFACE}" down 2>/dev/null || true
        if ip link set "${CAN_IFACE}" up type can bitrate "${CAN_BITRATE}" 2>/dev/null; then
            echo "[entrypoint] ${CAN_IFACE} is UP"
        else
            echo "[entrypoint] WARNING: could not bring up ${CAN_IFACE} — check --privileged / NET_ADMIN cap"
        fi
    fi
else
    echo "[entrypoint] note: ${CAN_IFACE} not present (no CAN device mapped in?)"
    echo "[entrypoint] piper_ros will not be able to talk to the arm until CAN is up."
fi

# ---- Hand off to whatever the user asked for --------------------------------
exec "$@"
