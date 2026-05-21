#!/bin/bash

set -euo pipefail

if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
	echo "Usage: $0 [target] [world] [ros2_ws]"
	echo "Defaults:"
	echo "  target=px4_sitl_default"
	echo "  world=empty"
	echo "  ros2_ws=<venom_px4_simulation>/mid360_sim_ws/src/fast_lio2_ego_planner_gazebo_mid360_sim/ros2_ws"
	exit 0
fi

TARGET=${1:-px4_sitl_default}
WORLD=${2:-empty}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="$(cd "${SCRIPT_DIR}/../../.." && pwd)"
SIM_ROOT="$(cd "${SRC_DIR}/.." && pwd)"
DEFAULT_MID360_WS="${SIM_ROOT}/mid360_sim_ws/src/fast_lio2_ego_planner_gazebo_mid360_sim/ros2_ws"
ROS2_WS=${3:-${ROS2_WS:-${MID360_SIM_WS_OVERRIDE:-${DEFAULT_MID360_WS}}}}
BUILD_DIR="${SRC_DIR}/build/${TARGET}"
ROS_SETUP=${ROS_SETUP:-/opt/ros/humble/setup.bash}
ROS2_OVERLAY_SETUP="${ROS2_WS}/install/setup.bash"
ROS2_PLUGIN_LIB="${ROS2_WS}/install/ros2_livox_simulation/lib/libros2_livox.so"

if [ ! -x "${BUILD_DIR}/bin/px4" ]; then
	echo "PX4 binary not found: ${BUILD_DIR}/bin/px4"
	echo "Build first with:"
	echo "  ${SCRIPT_DIR}/build_mid360_sitl.sh ${TARGET}"
	exit 1
fi

if [ ! -d "${BUILD_DIR}/build_gazebo-classic" ]; then
	echo "gazebo-classic build directory not found: ${BUILD_DIR}/build_gazebo-classic"
	echo "Build first with:"
	echo "  ${SCRIPT_DIR}/build_mid360_sitl.sh ${TARGET}"
	exit 1
fi

if [ ! -f "${ROS_SETUP}" ]; then
	echo "ROS 2 setup not found: ${ROS_SETUP}"
	exit 1
fi

if [ ! -f "${ROS2_OVERLAY_SETUP}" ]; then
	echo "ROS 2 workspace overlay not found: ${ROS2_OVERLAY_SETUP}"
	echo "Build the workspace first, for example:"
	echo "  cd ${ROS2_WS} && colcon build"
	exit 1
fi

if [ ! -f "${ROS2_PLUGIN_LIB}" ]; then
	echo "Mid360 ROS 2 plugin not found: ${ROS2_PLUGIN_LIB}"
	echo "Build ros2_livox_simulation first:"
	echo "  cd ${ROS2_WS} && colcon build --packages-select livox_ros_driver2 ros2_livox_simulation"
	exit 1
fi

set +u
source "${ROS_SETUP}"
source "${ROS2_OVERLAY_SETUP}"
set -u

export GAZEBO_PLUGIN_PATH="${ROS2_WS}/install/ros2_livox_simulation/lib:${GAZEBO_PLUGIN_PATH:-}"
export LD_LIBRARY_PATH="${ROS2_WS}/install/ros2_livox_simulation/lib:${LD_LIBRARY_PATH:-}"

echo "Using ROS 2 overlay: ${ROS2_WS}"
echo "Using Gazebo plugin: ${ROS2_PLUGIN_LIB}"

exec "${SCRIPT_DIR}/sitl_multiple_run.sh" -n 1 -m iris_mid360 -w "${WORLD}" -t "${TARGET}"
