#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PX4_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
STAMP="$(date +%Y%m%d_%H%M%S)"
OUT="$PX4_ROOT/mid360_px4_transfer_${STAMP}.tar.gz"

cd "$PX4_ROOT"

FILES=(
  "mid360_px4_demo"
  "ROMFS/px4fmu_common/init.d-posix/airframes/CMakeLists.txt"
  "ROMFS/px4fmu_common/init.d-posix/airframes/1016_gazebo-classic_iris_mid360"
  "src/modules/simulation/simulator_mavlink/sitl_targets_gazebo-classic.cmake"
  "Tools/simulation/gazebo-classic/sitl_run.sh"
  "Tools/simulation/gazebo-classic/sitl_multiple_run.sh"
  "Tools/simulation/gazebo-classic/README_mid360_ros2.md"
  "Tools/simulation/gazebo-classic/build_mid360_sitl.sh"
  "Tools/simulation/gazebo-classic/run_mid360_sitl.sh"
  "Tools/simulation/gazebo-classic/sitl_gazebo-classic/models/Mid360"
  "Tools/simulation/gazebo-classic/sitl_gazebo-classic/models/iris_mid360"
  "Tools/simulation/gazebo-classic/sitl_gazebo-classic/models/grey_wall"
  "Tools/simulation/gazebo-classic/sitl_gazebo-classic/models/first_2015_trash_can"
  "Tools/simulation/gazebo-classic/sitl_gazebo-classic/worlds/rescue_recon_full.world"
)

tar \
  --exclude="mid360_px4_demo/__pycache__" \
  --exclude="mid360_px4_demo/mid360_px4_transfer_*.tar.gz" \
  --exclude="*.pyc" \
  -czf "$OUT" \
  "${FILES[@]}"

echo "Created transfer bundle:"
echo "$OUT"
echo
echo "Copy it to the new PC, then extract it inside the new PX4-Autopilot folder:"
echo "  cd ~/Desktop/PX4-Autopilot"
echo "  tar -xzf /path/to/$(basename "$OUT")"
