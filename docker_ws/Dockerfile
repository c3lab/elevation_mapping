ARG ROS_DISTRO=jazzy
FROM ros:${ROS_DISTRO}

# ARG declared before FROM is out of scope after it: redeclare
ARG ROS_DISTRO
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
    ros-dev-tools \
    ros-${ROS_DISTRO}-rmw-zenoh-cpp \
    && rm -rf /var/lib/apt/lists/*

ENV RMW_IMPLEMENTATION=rmw_zenoh_cpp

WORKDIR /ros_ws
