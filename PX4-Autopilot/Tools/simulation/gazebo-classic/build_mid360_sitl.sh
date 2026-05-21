#!/bin/bash

set -euo pipefail

if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
	echo "Usage: $0 [target]"
	echo "Default target: px4_sitl_default"
	exit 0
fi

TARGET=${1:-px4_sitl_default}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="$(cd "${SCRIPT_DIR}/../../.." && pwd)"
BUILD_DIR="${SRC_DIR}/build/${TARGET}"
GAZEBO_BUILD_DIR="${BUILD_DIR}/build_gazebo-classic"
CCACHE_TEMP_DIR="${SRC_DIR}/build/.ccache-tmp"

mkdir -p "${CCACHE_TEMP_DIR}"
export CCACHE_TEMPDIR="${CCACHE_TEMP_DIR}"
export CCACHE_DISABLE=1

echo "Building PX4 target: ${TARGET}"
make -C "${SRC_DIR}" DONT_RUN=1 "${TARGET}"

echo "Configuring gazebo-classic plugins into ${GAZEBO_BUILD_DIR}"
cmake -S "${SRC_DIR}/Tools/simulation/gazebo-classic/sitl_gazebo-classic" -B "${GAZEBO_BUILD_DIR}" -DCMAKE_BUILD_TYPE=RelWithDebInfo

echo "Building gazebo-classic plugins"
cmake --build "${GAZEBO_BUILD_DIR}" -j"$(nproc)"

echo "Build complete."
echo "Run next:"
echo "  ${SRC_DIR}/Tools/simulation/gazebo-classic/run_mid360_sitl.sh ${TARGET}"
echo
echo "ROS 2 Mid360 plugin workspace expected by default:"
echo "  ${SRC_DIR}/../mid360_sim_ws/src/fast_lio2_ego_planner_gazebo_mid360_sim/ros2_ws"
