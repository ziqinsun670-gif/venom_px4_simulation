# venom_px4_simulation

Venom VNV 的 PX4 + Livox MID360 仿真资源快照。

本仓库从主仓库 PR #13 的 `PX4_simulation/` 抽出，用作主仓库的独立 submodule，避免把体积较大的 PX4 仿真源码直接塞进 `Venom_VNV`。

## 目录

- `PX4-Autopilot/`: 带 MID360 仿真修改的 PX4-Autopilot 源码快照
- `PX4-Autopilot/mid360_px4_demo/`: MID360 PX4 仿真启动脚本和相关资源

## 基础环境

- Ubuntu 22.04
- ROS 2 Humble
- Gazebo Classic
- PX4 SITL 依赖
- Livox MID360 / Livox SDK2 相关依赖

## 安装 PX4 通信代理

```bash
cd ~/workspaces
git clone https://github.com/eProsima/Micro-XRCE-DDS-Agent.git
cd Micro-XRCE-DDS-Agent
mkdir -p build
cd build
cmake ..
make -j"$(nproc)"
sudo make install
sudo ldconfig /usr/local/lib/
```

## 创建 ROS 2 工作区

```bash
mkdir -p ~/workspaces/px4_ros2_ws/src
cd ~/workspaces/px4_ros2_ws/src
```

## 安装 MID360 仿真相关包

```bash
git clone https://gitee.com/yuyuyue127/fast_lio2_ego_planner_gazebo_mid360_sim.git
```

将该仓库中的相关 ROS 2 包复制到 `~/workspaces/px4_ros2_ws/src/`，但不要复制 `livox_ros_driver2`。

## 安装 `px4_msgs`、`px4_ros_com` 和 Livox 驱动

```bash
cd ~/workspaces/px4_ros2_ws/src
git clone https://github.com/PX4/px4_msgs.git
git clone https://github.com/PX4/px4_ros_com.git
git clone https://github.com/Livox-SDK/livox_ros_driver2.git
```

## 安装 Livox-SDK2

```bash
cd ~/workspaces/px4_ros2_ws/src/livox_ros_driver2
git clone https://github.com/Livox-SDK/Livox-SDK2.git
cd Livox-SDK2
mkdir -p build
cd build
cmake ..
make -j"$(nproc)"
sudo make install
```

## 编译 ROS 2 工作区

```bash
cd ~/workspaces/px4_ros2_ws
rosdep install --from-paths src --ignore-src -r -y

cd ~/workspaces/px4_ros2_ws/src/livox_ros_driver2
source /opt/ros/humble/setup.sh
./build.sh humble

cd ~/workspaces/px4_ros2_ws
source /opt/ros/humble/setup.sh
colcon build --cmake-args -DCMAKE_BUILD_TYPE=Release
```

如需长期使用，可自行把工作区环境加入 shell 配置：

```bash
echo "source ~/workspaces/px4_ros2_ws/install/setup.bash" >> ~/.bashrc
```

## 编译 PX4-Autopilot

```bash
cd PX4-Autopilot
bash Tools/setup/ubuntu.sh
make px4_sitl_default
```

## 启动仿真

```bash
cd PX4-Autopilot/mid360_px4_demo
./start_fmu_stack.sh empty
```

`empty` 可以替换为自己的地图名称。Gazebo Classic 地图和模型资源位于：

```text
PX4-Autopilot/Tools/simulation/gazebo-classic/sitl_gazebo-classic
```
