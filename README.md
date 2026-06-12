# Piper ROS 2 Docker

Plug-and-play container with ROS 2 Humble + MoveIt 2 + `piper_ros` for the
AgileX Piper 6-DoF arm. Runs on any Ubuntu host (including 24.04) — the
container is Ubuntu 22.04 internally.

## Layout

```
piper-docker/
├── Dockerfile              # ROS 2 Humble + MoveIt + piper_ros (built from source)
├── docker-compose.yml      # Run the container with privileged + host net
├── ros_entrypoint.sh       # Sources ROS, brings up can0, execs the user command
└── scripts/
    ├── host_can_setup.sh   # Bring up can0 on the HOST before launching
    └── smoke_test.sh       # Verify everything is alive inside the container
```

## Prerequisites (on the host)

- Docker + Docker Compose v2 (`docker compose`, not `docker-compose`)
- The AgileX USB-to-CAN adapter plugged in (gs_usb driver, in mainline since 4.x)
- For RViz/MoveIt windows: an X server (you're already on a desktop Ubuntu)

## Build & run

```bash
# 1) (optional) Bring up CAN on the host. Easier for debugging because
#    `candump can0` works on the host too. If you skip this, the container's
#    entrypoint will bring it up itself (--privileged is set in compose).
chmod +x scripts/host_can_setup.sh
sudo ./scripts/host_can_setup.sh

# 2) Allow the container to draw on your X server (one-off per login session)
xhost +local:root

# 3) Build and start
docker compose up -d --build

# 4) Open a shell
docker compose exec piper bash

# 5) Inside the container, smoke test
bash scripts/smoke_test.sh
```

## Launching the arm

Inside the container:

```bash
# Bring up the driver against a single Piper arm on can0
ros2 launch piper start_single_piper.launch.py can_port:=can0 auto_enable:=true

# Or with RViz visualization
ros2 launch piper start_single_piper_rviz.launch.py can_port:=can0

# MoveIt demo (uses the piper_moveit config built from the workspace)
ros2 launch piper_with_gripper_moveit demo.launch.py
```

Topics you'll see:
- `/joint_states` — publish here to drive the arm
- `/joint_states_single` — feedback from the arm
- `/end_pose` — TCP pose
- `/arm_status` — status flags
- `/enable_flag` (Bool) or service `/enable_srv` — enable/disable the arm

## CAN gotchas

- The AgileX adapter shows up as a generic CAN net device once `gs_usb` is
  loaded. If `ip link show can0` returns "device not found", plug/unplug
  and check `dmesg | tail`.
- Always 1 Mbps for Piper. The entrypoint defaults to this.
- If you have *multiple* CAN devices, use the `find_all_can_port.sh` script
  shipped inside the `piper_ros` repo to map USB ports to interface names.

## Tightening security (optional)

`privileged: true` is the lazy option. To run with least privilege, edit
`docker-compose.yml` to use:

```yaml
cap_add: [NET_ADMIN]
devices: ["/dev/bus/usb:/dev/bus/usb"]
```

…but you'll need to keep CAN setup on the host side (`host_can_setup.sh`).

## Updating piper_ros

The Dockerfile pins to the `humble` branch via `--depth 1`. To pick up
upstream fixes, rebuild without cache:

```bash
docker compose build --no-cache
```

For full reproducibility, replace the `git clone` line in the Dockerfile
with a specific commit:

```dockerfile
RUN git clone https://github.com/agilexrobotics/piper_ros.git \
 && cd piper_ros && git checkout <commit-sha>
```
