#!/usr/bin/env bash
set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

"$SCRIPT_DIR/run_lidar_demo.sh" --duration 5 --min-rate 1
"$SCRIPT_DIR/run_control_interface_demo.sh" --timeout 10 --publish-seconds 3
