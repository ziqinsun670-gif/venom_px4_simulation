#!/usr/bin/env bash
set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/env.sh"
"${PYTHON_EXECUTABLE:-/usr/bin/python3}" "$SCRIPT_DIR/control_interface_demo.py" "$@"
