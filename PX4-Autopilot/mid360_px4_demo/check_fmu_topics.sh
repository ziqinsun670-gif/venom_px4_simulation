#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/env.sh"

TOPICS="$(ros2 topic list --no-daemon | sort)"

echo "PX4 /fmu topic check"
echo "$TOPICS" | sed -n '/^\/fmu\//p'
echo

REQUIRED_TOPICS=(
  "/fmu/in/offboard_control_mode"
  "/fmu/in/trajectory_setpoint"
  "/fmu/in/vehicle_command"
  "/fmu/out/vehicle_status"
  "/fmu/out/vehicle_local_position"
  "/fmu/out/vehicle_odometry"
)

missing=0
for topic in "${REQUIRED_TOPICS[@]}"; do
  if ! grep -qx "$topic" <<<"$TOPICS"; then
    echo "MISSING: $topic"
    missing=1
  fi
done

if [ "$missing" = "0" ]; then
  echo "PASS: required /fmu control topics are available."
  exit 0
fi

echo
echo "FAIL: required /fmu topics are missing."
echo "Start the stack and keep it running:"
echo "  cd ~/Desktop/PX4-Autopilot/mid360_px4_demo"
echo "  ./start_fmu_stack.sh empty"
exit 1
