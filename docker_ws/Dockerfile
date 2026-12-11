ARG ROS_DISTRO=jazzy
FROM ros:${ROS_DISTRO}

# ARG declared before FROM is out of scope after it: redeclare
ARG ROS_DISTRO
ENV DEBIAN_FRONTEND=noninteractive

# Build tools + everything elevation_mapping finds in CMakeLists.txt that the
# distro ships as a binary. ros:<distro> has no colcon, hence ros-dev-tools.
RUN apt-get update && apt-get install -y --no-install-recommends \
    ros-dev-tools \
    build-essential \
    git \
    openssh-client \
    libeigen3-dev \
    libboost-all-dev \
    libpcl-dev \
    ros-${ROS_DISTRO}-grid-map \
    ros-${ROS_DISTRO}-pcl-ros \
    ros-${ROS_DISTRO}-message-filters \
    ros-${ROS_DISTRO}-tf2-eigen \
    ros-${ROS_DISTRO}-tf2-geometry-msgs \
    ros-${ROS_DISTRO}-rviz2 \
    ros-${ROS_DISTRO}-rmw-zenoh-cpp \
    && rm -rf /var/lib/apt/lists/*

# ============================================================================
# kindr + kindr_ros, built once into the image under /opt/deps_ws.
#
# kindr_ros is the ROS 2 port, and that repository is private: the clone goes
# through the host's ssh-agent (`docker build --ssh default`, which `make build`
# passes), so no key ever lands in a layer.
# ============================================================================
ARG KINDR_URL=https://github.com/ANYbotics/kindr.git
ARG KINDR_ROS_URL=git@github.com:GabrieleSantangelo/kindr_ros2.git

WORKDIR /opt/deps_ws
RUN --mount=type=ssh \
    mkdir -p -m 0700 /root/.ssh && \
    ssh-keyscan github.com >> /root/.ssh/known_hosts && \
    mkdir src && \
    git clone --depth 1 ${KINDR_URL} src/kindr && \
    git clone --depth 1 ${KINDR_ROS_URL} src/kindr_ros

RUN . /opt/ros/${ROS_DISTRO}/setup.sh && \
    colcon build --cmake-args -DCMAKE_BUILD_TYPE=Release && \
    rm -rf build log

# Any shell in the container -- `docker exec` included -- gets ROS, the deps and
# the dev workspace (once it has been built) without sourcing by hand.
RUN printf '%s\n' \
    'source /opt/ros/'"${ROS_DISTRO}"'/setup.bash' \
    'source /opt/deps_ws/install/setup.bash' \
    '[ -f /ros_ws/install/setup.bash ] && source /ros_ws/install/setup.bash' \
    >> /root/.bashrc

# Every node here talks rmw_zenoh. The router is not started here: it is run
# elsewhere, and nodes find it on localhost:7447 (hence --net host).
ENV RMW_IMPLEMENTATION=rmw_zenoh_cpp
ENV ROS_DISTRO=${ROS_DISTRO}

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

WORKDIR /ros_ws
ENTRYPOINT ["/entrypoint.sh"]
CMD ["bash"]
