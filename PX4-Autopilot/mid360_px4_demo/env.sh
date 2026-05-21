#!/usr/bin/env bash
set -e

source /opt/ros/humble/setup.bash

export PYTHON_EXECUTABLE="${PYTHON_EXECUTABLE:-/usr/bin/python3}"
export Python3_EXECUTABLE="${Python3_EXECUTABLE:-$PYTHON_EXECUTABLE}"
export CCACHE_DIR="${CCACHE_DIR:-/tmp/ccache-$USER}"
export CCACHE_TEMPDIR="${CCACHE_TEMPDIR:-/tmp/ccache-tmp-$USER}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PX4_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SIM_ROOT="$(cd "$PX4_ROOT/.." && pwd)"
VENOM_WS="$(cd "$SIM_ROOT/../../../.." && pwd)"

PX4_ROS_SETUP_CANDIDATES=()

if [ -n "${PX4_ROS_WS:-}" ]; then
  PX4_ROS_SETUP_CANDIDATES+=("${PX4_ROS_WS%/}/install/setup.bash")
fi

PX4_ROS_SETUP_CANDIDATES+=(
  "$VENOM_WS/install/setup.bash"
)

for setup_file in "${PX4_ROS_SETUP_CANDIDATES[@]}"; do
  if [ -f "$setup_file" ]; then
    source "$setup_file"
    break
  fi
done

MID360_WS_CANDIDATES=(
  "$SIM_ROOT/mid360_sim_ws/src/fast_lio2_ego_planner_gazebo_mid360_sim/ros2_ws/install/setup.bash"
)

if [ -n "${MID360_SIM_WS_OVERRIDE:-}" ]; then
  MID360_WS_CANDIDATES=("${MID360_SIM_WS_OVERRIDE%/}/install/setup.bash" "${MID360_WS_CANDIDATES[@]}")
fi

for setup_file in "${MID360_WS_CANDIDATES[@]}"; do
  if [ -f "$setup_file" ]; then
    source "$setup_file"
    break
  fi
done

export ROS_DOMAIN_ID="${ROS_DOMAIN_ID:-0}"
export RMW_IMPLEMENTATION="${RMW_IMPLEMENTATION:-rmw_cyclonedds_cpp}"
export GAZEBO_MODEL_DATABASE_URI="${GAZEBO_MODEL_DATABASE_URI:-}"
