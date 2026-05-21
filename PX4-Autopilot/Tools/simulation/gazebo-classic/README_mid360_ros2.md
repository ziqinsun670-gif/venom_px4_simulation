# PX4 Mid360 ROS 2 SITL

该配置保留 PX4 的 `gazebo-classic` 车辆模型，并从本仓库内的 MID360 ROS 2 工作区加载 Livox Gazebo 插件。

默认 MID360 插件工作区：

```text
../mid360_sim_ws/src/fast_lio2_ego_planner_gazebo_mid360_sim/ros2_ws
```

相对于当前文件所在的 `PX4-Autopilot`，完整路径为：

```text
PX4-Autopilot/../mid360_sim_ws/src/fast_lio2_ego_planner_gazebo_mid360_sim/ros2_ws
```

## 改动内容

- `iris_mid360` 是 PX4 车辆模型。
- `Mid360/Mid360.sdf` 加载 `libros2_livox.so`。
- 插件发布：
  - `/scan`：`livox_ros_driver2/msg/CustomMsg`
  - `/scan_PointCloud2`：`sensor_msgs/msg/PointCloud2`

## 编译 MID360 ROS 2 插件

```bash
cd /path/to/venom_ws/src/Venom_VNV

export VENOM_VNV_ROOT="$(pwd)"
export VENOM_WS="$(cd "$VENOM_VNV_ROOT/../.." && pwd)"
export SIM_ROOT="$VENOM_VNV_ROOT/simulation/venom_px4_simulation"
export MID360_ROS2_WS="$SIM_ROOT/mid360_sim_ws/src/fast_lio2_ego_planner_gazebo_mid360_sim/ros2_ws"

cd "$MID360_ROS2_WS"
source /opt/ros/humble/setup.bash
source "$VENOM_WS/install/setup.bash"
colcon build --symlink-install --packages-select ros2_livox_simulation
```

## 编译 PX4/Gazebo

```bash
cd /path/to/venom_ws/src/Venom_VNV/simulation/venom_px4_simulation/PX4-Autopilot
Tools/simulation/gazebo-classic/build_mid360_sitl.sh
```

## 启动

```bash
cd /path/to/venom_ws/src/Venom_VNV/simulation/venom_px4_simulation/PX4-Autopilot
Tools/simulation/gazebo-classic/run_mid360_sitl.sh
```

可选参数：

```bash
Tools/simulation/gazebo-classic/run_mid360_sitl.sh px4_sitl_default empty /path/to/ros2_ws
```

## 验证

另开终端：

```bash
cd /path/to/venom_ws/src/Venom_VNV

export VENOM_VNV_ROOT="$(pwd)"
export VENOM_WS="$(cd "$VENOM_VNV_ROOT/../.." && pwd)"
export SIM_ROOT="$VENOM_VNV_ROOT/simulation/venom_px4_simulation"
export MID360_ROS2_WS="$SIM_ROOT/mid360_sim_ws/src/fast_lio2_ego_planner_gazebo_mid360_sim/ros2_ws"

source /opt/ros/humble/setup.bash
source "$VENOM_WS/install/setup.bash"
source "$MID360_ROS2_WS/install/setup.bash"
ros2 topic list | grep scan
ros2 topic echo /scan_PointCloud2 --once
```
