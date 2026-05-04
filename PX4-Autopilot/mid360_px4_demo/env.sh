#!/usr/bin/env bash
set -e

source /opt/ros/humble/setup.bash

PX4_ROS_WS="$HOME/Desktop/px4/install/setup.bash"

if [ -f "$PX4_ROS_WS" ]; then
  source "$PX4_ROS_WS"
fi

MID360_WS_CANDIDATES=(
  "$HOME/Desktop/fast_lio2_ego_planner_gazebo_mid360_sim/ros2_ws/install/setup.bash"
  "$HOME/Desktop/px4_f/fast_lio2_ego_planner_gazebo_mid360_sim/ros2_ws/install/setup.bash"
)

for setup_file in "${MID360_WS_CANDIDATES[@]}"; do
  if [ -f "$setup_file" ]; then
    source "$setup_file"
    break
  fi
done

export ROS_DOMAIN_ID="${ROS_DOMAIN_ID:-0}"
export RMW_IMPLEMENTATION="${RMW_IMPLEMENTATION:-rmw_cyclonedds_cpp}"
export GAZEBO_MODEL_DATABASE_URI="${GAZEBO_MODEL_DATABASE_URI:-}"
