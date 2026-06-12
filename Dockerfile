# =============================================================================
# Piper + MoveIt2 on ROS 2 Humble (Ubuntu 22.04)
# Plug-and-play container for the AgileX Piper 6-DoF arm.
# =============================================================================
FROM ros:humble-ros-base

ENV DEBIAN_FRONTEND=noninteractive
ENV ROS_DISTRO=humble
ENV WORKSPACE=/workspace

SHELL ["/bin/bash", "-c"]

# -----------------------------------------------------------------------------
# 1. System packages (CAN tooling, build tools, git, etc.)
# -----------------------------------------------------------------------------
RUN apt-get update && apt-get install -y --no-install-recommends \
        git \
        wget \
        curl \
        sudo \
        build-essential \
        cmake \
        python3-pip \
        python3-colcon-common-extensions \
        python3-rosdep \
        python3-vcstool \
        can-utils \
        ethtool \
        iproute2 \
        iputils-ping \
        net-tools \
        usbutils \
        kmod \
        vim \
        nano \
    && rm -rf /var/lib/apt/lists/*

# -----------------------------------------------------------------------------
# 2. ROS 2 Humble: desktop + MoveIt 2 + ros2_control + tooling
#    (desktop gives us RViz; moveit-servo enables jogging)
# -----------------------------------------------------------------------------
RUN apt-get update && apt-get install -y --no-install-recommends \
        ros-humble-desktop \
        ros-humble-moveit \
        ros-humble-moveit-servo \
        ros-humble-moveit-visual-tools \
        ros-humble-ros2-control \
        ros-humble-ros2-controllers \
        ros-humble-controller-manager \
        ros-humble-joint-trajectory-controller \
        ros-humble-joint-state-broadcaster \
        ros-humble-joint-state-publisher \
        ros-humble-joint-state-publisher-gui \
        ros-humble-gripper-controllers \
        ros-humble-trajectory-msgs \
        ros-humble-xacro \
        ros-humble-rviz2 \
        ros-humble-rqt-graph \
        ros-humble-rqt-tf-tree \
        ros-humble-rqt-reconfigure \
        ros-humble-joy \
        ros-humble-teleop-twist-joy \
        ros-humble-teleop-twist-keyboard \
    && rm -rf /var/lib/apt/lists/*

# -----------------------------------------------------------------------------
# 3. Python deps (Agilex Piper SDK + python-can)
# -----------------------------------------------------------------------------
RUN pip3 install --no-cache-dir \
        "python-can>=3.3.4" \
        piper_sdk

# -----------------------------------------------------------------------------
# 4. Create workspace, clone piper_ros (humble branch)
# -----------------------------------------------------------------------------
RUN mkdir -p ${WORKSPACE}/src
WORKDIR ${WORKSPACE}/src

# Official AgileX humble branch — pinned to a branch, not a commit, so you
# get bug fixes. If you want full reproducibility, replace with `--depth 1`
# and a specific commit SHA via `git checkout <sha>`.
RUN git clone --depth 1 -b humble https://github.com/agilexrobotics/piper_ros.git

# -----------------------------------------------------------------------------
# 5. Resolve dependencies with rosdep
# -----------------------------------------------------------------------------
WORKDIR ${WORKSPACE}
RUN apt-get update \
    && rosdep update --rosdistro=${ROS_DISTRO} \
    && rosdep install --from-paths src --ignore-src -r -y --rosdistro=${ROS_DISTRO} \
                      --skip-keys "warehouse_ros_mongo" \
    && rm -rf /var/lib/apt/lists/*

# -----------------------------------------------------------------------------
# 6. Build the workspace
# -----------------------------------------------------------------------------
RUN source /opt/ros/${ROS_DISTRO}/setup.bash \
    && colcon build --symlink-install --cmake-args -DCMAKE_BUILD_TYPE=Release

# -----------------------------------------------------------------------------
# 7. Entrypoint + bashrc auto-sourcing
# -----------------------------------------------------------------------------
COPY ros_entrypoint.sh /ros_entrypoint.sh
RUN chmod +x /ros_entrypoint.sh

RUN echo "source /opt/ros/${ROS_DISTRO}/setup.bash" >> /root/.bashrc \
    && echo "[ -f ${WORKSPACE}/install/setup.bash ] && source ${WORKSPACE}/install/setup.bash" >> /root/.bashrc \
    && echo "export ROS_DOMAIN_ID=\${ROS_DOMAIN_ID:-0}" >> /root/.bashrc

WORKDIR ${WORKSPACE}

ENTRYPOINT ["/ros_entrypoint.sh"]
CMD ["bash"]
