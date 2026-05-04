# Move MID360 PX4 Demo To A New PC

There are two parts:

1. This demo folder: `mid360_px4_demo`
2. The PX4/Gazebo MID360 simulation files in this `PX4-Autopilot` tree

Copying only `mid360_px4_demo` is not enough unless the new PC already has the same PX4 MID360 simulation target.

## Export From This PC

From this PC:

```bash
cd ~/Desktop/PX4-Autopilot
./mid360_px4_demo/create_transfer_bundle.sh
```

This creates a tarball under:

```bash
~/Desktop/PX4-Autopilot/
```

Copy that tarball to the new PC.

## Prepare The New PC

Use the same style of environment as this machine:

- ROS 2 Humble
- Gazebo Classic 11
- PX4-Autopilot
- MicroXRCEAgent
- `px4_msgs` installed in a ROS 2 workspace
- `livox_ros_driver2`
- the MID360 Gazebo plugin workspace that contains `ros2_livox_simulation`

Recommended directory layout:

```bash
~/Desktop/PX4-Autopilot
~/Desktop/px4
~/Desktop/fast_lio2_ego_planner_gazebo_mid360_sim/ros2_ws
```

Build or install these before running the demo.

The official `livox_ros_driver2` package is not enough by itself for Gazebo simulation. PX4 Gazebo needs this plugin file:

```bash
install/ros2_livox_simulation/lib/libros2_livox.so
```

This repository also checks this alternate path, because this machine has it there:

```bash
~/Desktop/px4_f/fast_lio2_ego_planner_gazebo_mid360_sim/ros2_ws
```

If your plugin workspace is somewhere else, run PX4 with:

```bash
MID360_SIM_WS_OVERRIDE=/path/to/ros2_ws make px4_sitl_default gazebo-classic_iris_mid360
```

## Apply The Bundle On The New PC

Put the tarball beside the new `PX4-Autopilot` folder, then:

```bash
cd ~/Desktop/PX4-Autopilot
tar -xzf ~/Desktop/mid360_px4_transfer_*.tar.gz
```

Then rebuild PX4:

```bash
cd ~/Desktop/PX4-Autopilot
make px4_sitl_default
```

## Recommended Shell Environment

Add these to `~/.bashrc` on the new PC, adjusting paths if needed:

```bash
source /opt/ros/humble/setup.bash

if [ -f "$HOME/Desktop/fast_lio2_ego_planner_gazebo_mid360_sim/ros2_ws/install/setup.bash" ]; then
  source "$HOME/Desktop/fast_lio2_ego_planner_gazebo_mid360_sim/ros2_ws/install/setup.bash"
fi

if [ -f "$HOME/Desktop/px4_f/fast_lio2_ego_planner_gazebo_mid360_sim/ros2_ws/install/setup.bash" ]; then
  source "$HOME/Desktop/px4_f/fast_lio2_ego_planner_gazebo_mid360_sim/ros2_ws/install/setup.bash"
fi

if [ -f "$HOME/Desktop/px4/install/setup.bash" ]; then
  source "$HOME/Desktop/px4/install/setup.bash"
fi

export ROS_DOMAIN_ID=0
export RMW_IMPLEMENTATION=rmw_cyclonedds_cpp
export GAZEBO_MODEL_DATABASE_URI=""
```

Open a new terminal after editing `~/.bashrc`.

## Run On The New PC

Start the stack and keep it running:

```bash
cd ~/Desktop/PX4-Autopilot/mid360_px4_demo
./start_fmu_stack.sh empty
```

Check `/fmu` topics:

```bash
cd ~/Desktop/PX4-Autopilot/mid360_px4_demo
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
