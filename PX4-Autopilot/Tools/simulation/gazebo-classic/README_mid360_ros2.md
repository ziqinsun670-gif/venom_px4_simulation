# PX4 Mid360 ROS 2 SITL

This setup keeps the PX4 vehicle model in the `gazebo-classic` tree and uses the ROS 2 Livox plugin from the local workspace at:

`/home/hyq/Desktop/fast_lio2_ego_planner_gazebo_mid360_sim/ros2_ws`

## What changed

- `iris_mid360` remains the PX4 vehicle model.
- `Mid360/Mid360.sdf` now loads `libros2_livox.so` instead of exposing only a plain Gazebo ray sensor.
- The plugin publishes:
  - `/scan` as `livox_ros_driver2/msg/CustomMsg`
  - `/scan_PointCloud2` as `sensor_msgs/msg/PointCloud2`

## Build

```bash
cd /home/hyq/Desktop/PX4-Autopilot
Tools/simulation/gazebo-classic/build_mid360_sitl.sh
```

If the ROS 2 Livox workspace is not built yet:

```bash
source /opt/ros/humble/setup.bash
cd /home/hyq/Desktop/fast_lio2_ego_planner_gazebo_mid360_sim/ros2_ws
colcon build --packages-select livox_ros_driver2 ros2_livox_simulation
```

## Run

```bash
cd /home/hyq/Desktop/PX4-Autopilot
Tools/simulation/gazebo-classic/run_mid360_sitl.sh
```

Optional arguments:

```bash
Tools/simulation/gazebo-classic/run_mid360_sitl.sh px4_sitl_default empty /home/hyq/Desktop/fast_lio2_ego_planner_gazebo_mid360_sim/ros2_ws
```

## Verify

In another shell:

```bash
source /opt/ros/humble/setup.bash
source /home/hyq/Desktop/fast_lio2_ego_planner_gazebo_mid360_sim/ros2_ws/install/setup.bash
ros2 topic list | grep scan
ros2 topic echo /scan --once
```
