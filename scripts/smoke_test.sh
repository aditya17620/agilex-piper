#!/bin/bash
# =============================================================================
# smoke_test.sh — verify the container is set up correctly.
# Run inside the container: docker compose exec piper bash scripts/smoke_test.sh
# =============================================================================
set -e
echo "===== ROS env ====="
echo "ROS_DISTRO=${ROS_DISTRO}"
ros2 --version || true
ros2 pkg list | grep -E "^(piper|moveit|controller_manager)" | head -20

echo
echo "===== Workspace packages ====="
ros2 pkg list | grep -i piper || echo "no piper_* packages found — did the workspace build?"

echo
echo "===== CAN interface ====="
ip -brief link show can0 || echo "can0 not present"

echo
echo "===== piper_sdk (python) ====="
python3 -c "import piper_sdk; print('piper_sdk version:', piper_sdk.__version__ if hasattr(piper_sdk,'__version__') else 'installed')"

echo
echo "===== MoveIt available ====="
ros2 pkg list | grep -E "^moveit" | head -5

echo
echo "All checks finished."
