#!/bin/bash
set -e

source /opt/ros/${ROS_DISTRO}/setup.bash
source /opt/deps_ws/install/setup.bash

# The host's ros_ws is bind-mounted at /ros_ws, and build/, install/ and log/
# are mounted over it from the host's .cache: colcon uses its default paths, the
# host's ros_ws holds sources only, and the build is reused across runs.
if [ -d /ros_ws/src ]; then
    cd /ros_ws

    # SKIP_BUILD goes straight to the shell. Unset by default: the safe failure
    # is a wasted rebuild, not running yesterday's binaries.
    if [ -n "${SKIP_BUILD:-}" ]; then
        echo ">> SKIP_BUILD set - using /ros_ws/install as it stands, not building"
    else
        colcon build --symlink-install --cmake-args -DCMAKE_BUILD_TYPE=Release
    fi

    if [ -f /ros_ws/install/setup.bash ]; then
        source /ros_ws/install/setup.bash
    else
        echo ">> no /ros_ws/install to source - build the workspace at least once" >&2
    fi
fi

exec "$@"
