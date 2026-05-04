#!/usr/bin/env bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/env.sh"

WORLD="empty"
GUI=0

for arg in "$@"; do
  case "$arg" in
    -h|--help)
      echo "Usage: $0 [empty|WORLD_NAME] [--gui]"
      echo
      echo "Starts MicroXRCEAgent and PX4 Gazebo Classic MID360 SITL."
      echo "Keep this terminal open to keep /fmu topics alive."
      echo
      echo "Examples:"
      echo "  $0 empty"
      echo "  $0 rescue_recon_full"
      echo "  $0 empty --gui"
      exit 0
      ;;
    --gui)
      GUI=1
      ;;
    *)
      WORLD="$arg"
      ;;
  esac
done

if pgrep -x px4 >/dev/null || pgrep -x gzserver >/dev/null || pgrep -f "gz model --verbose --spawn-file" >/dev/null; then
  echo "ERROR: PX4/Gazebo already appears to be running."
  echo "Close the existing simulation terminal with Ctrl+C before starting another one."
  echo
  pgrep -af "px4|gzserver|gzclient|gz model|sitl_run|ninja" || true
  exit 1
fi

AGENT_PID=""
if pgrep -x MicroXRCEAgent >/dev/null; then
  echo "MicroXRCEAgent is already running."
else
  echo "Starting MicroXRCEAgent udp4 -p 8888 ..."
  MicroXRCEAgent udp4 -p 8888 >/tmp/mid360_px4_demo_agent.log 2>&1 &
  AGENT_PID="$!"
  sleep 1
fi

cleanup() {
  if [ -n "$AGENT_PID" ]; then
    kill "$AGENT_PID" 2>/dev/null || true
  fi
}
trap cleanup EXIT

TARGET="gazebo-classic_iris_mid360"
if [ "$WORLD" != "empty" ] && [ "$WORLD" != "none" ]; then
  TARGET="${TARGET}__${WORLD}"
fi

cd "$HOME/Desktop/PX4-Autopilot"

if [ "$GUI" = "1" ]; then
  unset HEADLESS
  echo "Starting PX4 SITL with Gazebo GUI: $TARGET"
else
  export HEADLESS=1
  echo "Starting PX4 SITL headless: $TARGET"
fi

echo
echo "Keep this terminal open. /fmu topics disappear when this process stops."
echo "Use Ctrl+C here to stop the simulation cleanly."
echo

make px4_sitl_default "$TARGET"
