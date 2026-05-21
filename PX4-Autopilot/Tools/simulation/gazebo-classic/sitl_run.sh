#!/usr/bin/env bash
set -e

if [ "$#" -lt 6 ]; then
	echo usage: sitl_run.sh sitl_bin debugger model world src_path build_path
	exit 1
fi

if [[ -n "$DONT_RUN" ]]; then
	echo "Not running simulation (DONT_RUN is set)."
	exit 0
fi

sitl_bin="$1"
debugger="$2"
model="$3"
world="$4"
src_path="$5"
build_path="$6"

echo SITL ARGS

echo sitl_bin: $sitl_bin
echo debugger: $debugger
echo model: $model
echo world: $world
echo src_path: $src_path
echo build_path: $build_path

rootfs="$build_path/rootfs" # this is the working directory
mkdir -p "$rootfs"

if [ "$model" == "" ] || [ "$model" == "none" ]; then
	echo "empty model, setting iris as default"
	model="iris"
fi

if [ "$model" == "iris_mid360" ]; then
	ROS_SETUP=${ROS_SETUP:-/opt/ros/humble/setup.bash}
	PYTHON_EXECUTABLE=${PYTHON_EXECUTABLE:-/usr/bin/python3}
	SIM_ROOT="$(cd "${src_path}/.." && pwd)"
	VENOM_WS="$(cd "${SIM_ROOT}/../../../.." && pwd)"
	PX4_ROS_WS=${PX4_ROS_WS:-${VENOM_WS}}
	PX4_ROS_OVERLAY_SETUP="${PX4_ROS_WS}/install/setup.bash"

	if [ ! -f "${ROS_SETUP}" ]; then
		echo "ROS 2 setup not found: ${ROS_SETUP}"
		exit 1
	fi

	set +u
	source "${ROS_SETUP}"

	if [ -f "${PX4_ROS_OVERLAY_SETUP}" ]; then
		source "${PX4_ROS_OVERLAY_SETUP}"
	else
		echo "PX4 ROS 2 workspace overlay not found: ${PX4_ROS_OVERLAY_SETUP}"
		echo "Build px4_msgs/px4_ros_com first:"
		echo "  cd ${PX4_ROS_WS} && colcon build"
		exit 1
	fi

	MID360_SIM_WS=""
	MID360_SIM_CANDIDATES=()

	if [ -n "${ROS2_WS:-}" ]; then
		MID360_SIM_CANDIDATES+=("${ROS2_WS}")
	fi

	if [ -n "${MID360_SIM_WS_OVERRIDE:-}" ]; then
		MID360_SIM_CANDIDATES+=("${MID360_SIM_WS_OVERRIDE}")
	fi

	MID360_SIM_CANDIDATES+=(
		"${SIM_ROOT}/mid360_sim_ws/src/fast_lio2_ego_planner_gazebo_mid360_sim/ros2_ws"
	)

	for candidate_ws in "${MID360_SIM_CANDIDATES[@]}"; do
		candidate_plugin="${candidate_ws}/install/ros2_livox_simulation/lib/libros2_livox.so"
		if [ -f "${candidate_plugin}" ]; then
			MID360_SIM_WS="${candidate_ws}"
			break
		fi
	done

	if [ -z "${MID360_SIM_WS}" ]; then
		echo "Mid360 Gazebo plugin not found: install/ros2_livox_simulation/lib/libros2_livox.so"
		echo "Checked workspaces:"
		for candidate_ws in "${MID360_SIM_CANDIDATES[@]}"; do
			echo "  ${candidate_ws}"
		done
		echo
		echo "Important: Livox-SDK2 and livox_ros_driver2 alone are not enough for Gazebo simulation."
		echo "You also need the ros2_livox_simulation package that builds libros2_livox.so."
		echo "If it is in another workspace, run with:"
		echo "  MID360_SIM_WS_OVERRIDE=/path/to/ros2_ws make px4_sitl_default gazebo-classic_iris_mid360"
		exit 1
	fi

	MID360_SIM_OVERLAY_SETUP="${MID360_SIM_WS}/install/setup.bash"
	MID360_SIM_PLUGIN_DIR="${MID360_SIM_WS}/install/ros2_livox_simulation/lib"

	if [ -f "${MID360_SIM_OVERLAY_SETUP}" ]; then
		source "${MID360_SIM_OVERLAY_SETUP}"
	fi

	export GAZEBO_PLUGIN_PATH="${MID360_SIM_PLUGIN_DIR}:${GAZEBO_PLUGIN_PATH:-}"
	export LD_LIBRARY_PATH="${MID360_SIM_PLUGIN_DIR}:${LD_LIBRARY_PATH:-}"
fi

# To disable user input
if [[ -n "$NO_PXH" ]]; then
	no_pxh=-d
else
	no_pxh=""
fi

# To disable user input
if [[ -n "$VERBOSE_SIM" ]]; then
	verbose="--verbose"
else
	verbose=""
fi

# Disable follow mode
if [[ "$PX4_NO_FOLLOW_MODE" != "1" ]]; then
	follow_mode="--gui-client-plugin libgazebo_user_camera_plugin.so"
else
	follow_mode=""
fi

# To use gazebo_ros ROS2 plugins
if [[ -n "$ROS_VERSION" ]] && [ "$ROS_VERSION" == "2" ]; then
	ros_args="-s libgazebo_ros_init.so -s libgazebo_ros_factory.so"
else
	ros_args=""
fi

# kill process names that might still
# be running from last time
pkill -x gazebo || true

export PX4_SIM_MODEL=gazebo-classic_${model}
export PX4_SIM_WORLD=${world}

SIM_PID=0

if [ -x "$(command -v gazebo)" ]; then
	# Get the model name
	model_name="${model}"

	# Set the plugin path so Gazebo finds our model and sim
	source "$src_path/Tools/simulation/gazebo-classic/setup_gazebo.bash" "${src_path}" "${build_path}"
	if [ -z $PX4_SITL_WORLD ]; then
		# Spawn predefined world
		if [ "$world" == "none" ]; then
			if [ -f ${src_path}/Tools/simulation/gazebo-classic/sitl_gazebo-classic/worlds/${model}.world ]; then
				echo "empty world, default world ${model}.world for model found"
				world_path="${src_path}/Tools/simulation/gazebo-classic/sitl_gazebo-classic/worlds/${model}.world"
			else
				echo "empty world, setting empty.world as default"
				world_path="${src_path}/Tools/simulation/gazebo-classic/sitl_gazebo-classic/worlds/empty.world"
			fi
		else
			# Spawn selected world if world with model name doesn't exist
			world_path="${src_path}/Tools/simulation/gazebo-classic/sitl_gazebo-classic/worlds/${world}.world"
		fi
	else
		if [ -f ${src_path}/Tools/simulation/gazebo-classic/sitl_gazebo-classic/worlds/${PX4_SITL_WORLD}.world ]; then
			# Spawn world by name if exists in the worlds directory from environment variable
			world_path="${src_path}/Tools/simulation/gazebo-classic/sitl_gazebo-classic/worlds/${PX4_SITL_WORLD}.world"
		else
			# Spawn world from environment variable with absolute path
			world_path="$PX4_SITL_WORLD"
		fi
	fi
	gzserver $verbose $world_path $ros_args &
	SIM_PID=$!

	# Check all paths in ${GAZEBO_MODEL_PATH} for specified model
	IFS_bak=$IFS
	IFS=":"
	for possible_model_path in ${GAZEBO_MODEL_PATH}; do
		if [ -z $possible_model_path ]; then
			continue
		fi
		# trim \r from path
		possible_model_path=$(echo $possible_model_path | tr -d '\r')
		if test -f "${possible_model_path}/${model}/${model}.sdf" || test -f "${possible_model_path}/${model}/${model}.sdf.jinja"; then
			modelpath=$possible_model_path
			break
		fi
	done
	IFS=$IFS_bak

	if [ -z $modelpath ]; then
		echo "Model ${model} not found in model path: ${GAZEBO_MODEL_PATH}"
		exit 1
	else
		echo "Using: ${modelpath}/${model}"
	fi

	model_sdf="${modelpath}/${model}/${model_name}.sdf"
	jinja_template="${modelpath}/${model}/${model_name}.sdf.jinja"
	if [ -f "${jinja_template}" ]; then
		model_sdf="/tmp/${model_name}.sdf"
		"${PYTHON_EXECUTABLE:-/usr/bin/python3}" "${src_path}/Tools/simulation/gazebo-classic/sitl_gazebo-classic/scripts/jinja_gen.py" \
			"${jinja_template}" \
			"${src_path}/Tools/simulation/gazebo-classic/sitl_gazebo-classic" \
			--mavlink_tcp_port 4560 \
			--mavlink_udp_port 14560 \
			--mavlink_id 1 \
			--gst_udp_port 5600 \
			--video_uri 5600 \
			--mavlink_cam_udp_port 14530 \
			--output-file "${model_sdf}"
	fi

	while gz model --verbose --spawn-file="${model_sdf}" --model-name=${model} -x 1.01 -y 0.98 -z 0.83 2>&1 | grep -q "An instance of Gazebo is not running."; do
		echo "gzserver not ready yet, trying again!"
		sleep 1
	done

	if [[ -n "$HEADLESS" ]]; then
		echo "not running gazebo gui"
	else
		# gzserver needs to be running to avoid a race. Since the launch
		# is putting it into the background we need to avoid it by backing off
		sleep 3
		nice -n 20 gzclient --verbose $follow_mode &
		GUI_PID=$!
	fi
else
	echo "You need to have gazebo simulator installed!"
	exit 1
fi

pushd "$rootfs" >/dev/null

# Do not exit on failure now from here on because we want the complete cleanup
set +e

sitl_command="\"$sitl_bin\" $no_pxh \"$build_path\"/etc"

echo SITL COMMAND: $sitl_command

if [ "$debugger" == "lldb" ]; then
	eval lldb -- $sitl_command
elif [ "$debugger" == "gdb" ]; then
	eval gdb --args $sitl_command
elif [ "$debugger" == "valgrind" ]; then
	eval valgrind --track-origins=yes --leak-check=full -v $sitl_command
elif [ "$debugger" == "callgrind" ]; then
	eval valgrind --tool=callgrind -v $sitl_command
else
	eval $sitl_command
fi

popd >/dev/null

kill -9 $SIM_PID
if [[ ! -n "$HEADLESS" ]]; then
	kill -9 $GUI_PID
fi
