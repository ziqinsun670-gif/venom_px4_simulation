# Move MID360 PX4 Demo To A New PC

The preferred migration path is to move this whole submodule:

```text
simulation/venom_px4_simulation
```

It contains both:

1. `PX4-Autopilot/`: the PX4/Gazebo MID360 target
2. `mid360_sim_ws/`: the MID360 ROS 2 plugin workspace source

Copying only `PX4-Autopilot/mid360_px4_demo` is not enough unless the new PC already has the same PX4 MID360 simulation target and `ros2_livox_simulation` plugin workspace.

## Export From This PC

From the local PX4 tree:

```bash
cd /path/to/venom_px4_simulation/PX4-Autopilot
./mid360_px4_demo/create_transfer_bundle.sh
```

This creates a tarball under the current `PX4-Autopilot` folder. Copy that tarball to the new PC.

## Prepare The New PC

Install or build:

- ROS 2 Humble
- Gazebo Classic 11
- PX4 SITL dependencies
- MicroXRCEAgent
- `px4_msgs`
- `livox_ros_driver2`
- the MID360 Gazebo plugin workspace that builds `ros2_livox_simulation`

In this repository layout, the plugin workspace is:

```text
venom_px4_simulation/mid360_sim_ws/src/fast_lio2_ego_planner_gazebo_mid360_sim/ros2_ws
```

PX4 Gazebo needs this plugin file:

```text
install/ros2_livox_simulation/lib/libros2_livox.so
```

If your plugin workspace is somewhere else, run PX4 with:

```bash
MID360_SIM_WS_OVERRIDE=/path/to/ros2_ws make px4_sitl_default gazebo-classic_iris_mid360
```

## Apply The Bundle On The New PC

Put the tarball beside the new `PX4-Autopilot` folder, then:

```bash
cd /path/to/PX4-Autopilot
tar -xzf /path/to/mid360_px4_transfer_*.tar.gz
```

Then rebuild PX4:

```bash
cd /path/to/PX4-Autopilot
make px4_sitl_default
```

## Recommended Shell Environment

Adjust paths for the new machine:

```bash
source /opt/ros/humble/setup.bash
source /path/to/ros2_ws/install/setup.bash
source /path/to/venom_px4_simulation/mid360_sim_ws/src/fast_lio2_ego_planner_gazebo_mid360_sim/ros2_ws/install/setup.bash

export ROS_DOMAIN_ID=0
export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp
export GAZEBO_MODEL_DATABASE_URI=""
```

## Run On The New PC

Start the stack and keep it running:

```bash
cd /path/to/venom_px4_simulation/PX4-Autopilot/mid360_px4_demo
./start_fmu_stack.sh empty
```

Check `/fmu` topics:

```bash
./check_fmu_topics.sh
```

Run dry demos:

```bash
./run_dry_demos.sh
```

Run the real Offboard takeoff demo:

```bash
./run_takeoff_demo.sh --altitude 1.0 --hold 8
```

Use Gazebo GUI only when needed:

```bash
./start_fmu_stack.sh empty --gui
```

## Important

`/fmu` topics only exist while PX4 SITL and MicroXRCEAgent are running. If you stop `start_fmu_stack.sh`, the `/fmu` topics disappear.
