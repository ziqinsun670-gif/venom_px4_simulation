# venom_px4_simulation 使用说明

`venom_px4_simulation` 是 Venom VNV 项目里的 PX4 SITL、Gazebo Classic、Livox MID360 仿真包。主 README 只说明拉取、依赖、目录布局和使用入口；完整编译、启动、测试、排错命令放在 [BUILD_AND_TEST.md](./BUILD_AND_TEST.md)。

## 1. 拉取后先补齐的包和依赖

### 1.1 推荐环境

- Ubuntu 22.04 + ROS 2 Humble + Gazebo Classic 11。
- 终端编译 ROS 2 包时使用系统 Python：`/usr/bin/python3`。
- 不建议在 Conda 环境中编译 `px4_msgs`、`livox_ros_driver2`、`ros2_livox_simulation`。如果当前终端启用了 Conda，先执行：

```bash
# 如果当前终端没有启用 Conda，这行也不会让脚本中断。
conda deactivate 2>/dev/null || true
```

基础工具建议先安装：

```bash
sudo apt update
sudo apt install -y git cmake ninja-build build-essential
sudo apt install -y python3-colcon-common-extensions python3-rosdep python3-vcstool python3-empy
sudo apt install -y ros-humble-rmw-cyclonedds-cpp
```

PX4 SITL 的系统依赖由 PX4 自带脚本安装，首次编译前执行一次即可，完整命令见 [BUILD_AND_TEST.md](./BUILD_AND_TEST.md#5-编译-px4-sitl)。

### 1.2 目录：放在 VNV 工作区内（个人编写目录）

推荐把本包作为 `Venom_VNV` 的子模块使用，这样脚本会自动按相对路径找到主 ROS 2 工作区和 MID360 插件工作区。

```text
venom_ws/
└── src/
    └── Venom_VNV/
        ├── driver/
        │   ├── venom_px4_bridge/      # px4_msgs
        │   ├── livox_ros_driver2/     # Livox ROS 2 驱动和消息
        │   └── Livox-SDK2/            # 真实 Livox 驱动需要的 SDK
        └── simulation/
            └── venom_px4_simulation/
                ├── PX4-Autopilot/
                └── mid360_sim_ws/
```

从零拉取 VNV 工作区：

```bash
mkdir -p "${HOME}/venom_ws/src"
cd "${HOME}/venom_ws/src"

# 如果使用自己的 fork，把 URL 换成自己的 Venom_VNV 仓库地址。
git clone --recursive https://github.com/Venom-Algorithm/Venom_VNV.git

cd Venom_VNV
git submodule update --init --recursive simulation/venom_px4_simulation
git submodule update --init --recursive driver/venom_px4_bridge
git submodule update --init --recursive driver/livox_ros_driver2
```

如果 `driver/Livox-SDK2` 还不存在，可以放在 VNV 的 `driver` 目录：

```bash
cd "${HOME}/venom_ws/src/Venom_VNV/driver"
git clone https://github.com/Livox-SDK/Livox-SDK2.git
```

MID360 Gazebo 仿真包由 `venom_px4_simulation` 内部子模块提供。缺失时执行：

```bash
cd "${HOME}/venom_ws/src/Venom_VNV/simulation/venom_px4_simulation"
git submodule update --init --recursive mid360_sim_ws/src/fast_lio2_ego_planner_gazebo_mid360_sim
```

### 1.3 独立使用时的推荐目录

不强制新建 VNV 工作区。若只想单独使用 PX4 MID360 仿真，建议把仿真包、ROS 2 依赖工作区和第三方 SDK 分开：

```text
venom_px4_sim_env/
├── venom_px4_simulation/
├── px4_ros_ws/
│   └── src/
│       ├── venom_px4_bridge/          # 必需：推荐使用其中的 px4_msgs
│       ├── livox_ros_driver2/         # 必需：提供 Livox ROS 2 消息/驱动
│       └── px4_ros_com/               # 可选：只在运行 PX4 官方 ROS 2 示例时需要
└── third_party/
    └── Livox-SDK2/                    # 真实 Livox 驱动需要
```

独立拉取命令：

```bash
export PX4_SIM_ENV="${HOME}/venom_px4_sim_env"

mkdir -p "${PX4_SIM_ENV}/px4_ros_ws/src"
mkdir -p "${PX4_SIM_ENV}/third_party"

cd "${PX4_SIM_ENV}"
git clone https://github.com/Venom-Algorithm/venom_px4_simulation.git
cd venom_px4_simulation
git submodule update --init --recursive

cd "${PX4_SIM_ENV}/px4_ros_ws/src"
git clone https://github.com/Venom-Algorithm/venom_px4_bridge.git
git clone https://github.com/Livox-SDK/livox_ros_driver2.git

cd "${PX4_SIM_ENV}/third_party"
git clone https://github.com/Livox-SDK/Livox-SDK2.git
```

独立目录下启动前至少需要指定 ROS 2 依赖工作区：

```bash
export PX4_ROS_WS="${PX4_SIM_ENV}/px4_ros_ws"
```

如果 MID360 仿真工作区没有放在本包默认位置，或者脚本找不到 `libros2_livox.so`，再指定：

```bash
export MID360_SIM_WS_OVERRIDE="/path/to/mid360/ros2_ws"
```

### 1.4 必须注意的依赖关系

`px4_msgs` 必须和当前包里的 `PX4-Autopilot/msg` 来自同一套消息定义。若运行 demo 时出现 `invalid data size`、`string data is not null-terminated`，常见原因是 ROS 2 侧 `px4_msgs` 与当前 PX4 固件消息不匹配，需要同步并重新编译 `px4_msgs`。

`px4_ros_com` 不是当前 `mid360_px4_demo` 的强制依赖。当前 demo 直接使用 `/fmu/in/*`、`/fmu/out/*` 和 `px4_msgs`；只有运行 PX4 官方 ROS 2 示例时才需要额外编译 `px4_ros_com`。

`livox_ros_driver2` 和 `Livox-SDK2` 不等于 MID360 Gazebo 仿真插件。Gazebo 中的虚拟 MID360 加载的是 `ros2_livox_simulation` 编译出的 `libros2_livox.so`，该包位于：

```text
mid360_sim_ws/src/fast_lio2_ego_planner_gazebo_mid360_sim/ros2_ws
```

`MicroXRCEAgent` 必须能在终端中直接调用，它负责把 PX4 的 `uxrce_dds_client` 接到 ROS 2 DDS。启动脚本会自动执行：

```bash
MicroXRCEAgent udp4 -p 8888
```

### 1.5 需要按机器修改的配置

| 配置项 | 作用 | 什么时候需要改 |
| --- | --- | --- |
| `PX4_ROS_WS` | ROS 2 依赖工作区，里面应有 `px4_msgs`、`livox_ros_driver2` 等包的编译结果 | 独立使用、不在 `Venom_VNV` 默认目录时 |
| `MID360_SIM_WS_OVERRIDE` | MID360 Gazebo 插件工作区，里面应有 `install/ros2_livox_simulation/lib/libros2_livox.so` | MID360 插件不在本包默认子目录时 |
| `PYTHON_EXECUTABLE` | ROS 2/colcon 编译使用的 Python | Conda 抢占 `python3` 时设为 `/usr/bin/python3` |
| `ROS_DOMAIN_ID` | ROS 2 DDS 域 ID | 同一网络/同一机器有多套 ROS 2 系统时 |
| `RMW_IMPLEMENTATION` | ROS 2 DDS 实现 | 默认使用 `rmw_cyclonedds_cpp`，除非工程另有要求 |
| `HEADLESS` | 是否无 GUI 启动 Gazebo | 脚本默认无 GUI，传 `--gui` 会取消 |

不要把 `/home/某个用户名/...` 这类个人绝对路径写入脚本。文档命令统一使用 `VENOM_VNV_ROOT`、`VENOM_WS`、`SIM_ROOT`、`PX4_ROOT`、`MID360_ROS2_WS` 这些变量，换机器时只需要改第一行 `cd` 或导出对应变量。

## 2. 项目结构和使用入口

### 2.1 目录结构

```text
venom_px4_simulation/
├── README.md
├── BUILD_AND_TEST.md
├── PX4-Autopilot/
│   ├── Tools/simulation/gazebo-classic/
│   │   └── sitl_gazebo-classic/
│   │       ├── models/Mid360/
│   │       └── worlds/
│   └── mid360_px4_demo/
│       ├── env.sh
│       ├── start_fmu_stack.sh
│       ├── check_fmu_topics.sh
│       ├── run_lidar_demo.sh
│       ├── run_control_interface_demo.sh
│       └── run_takeoff_demo.sh
└── mid360_sim_ws/
    └── src/fast_lio2_ego_planner_gazebo_mid360_sim/
        └── ros2_ws/
```

核心文件说明：

- `PX4-Autopilot`：带 `iris_mid360` 机型、MID360 模型、Gazebo Classic world 的 PX4 SITL 树。
- `mid360_sim_ws`：MID360 Gazebo 插件工作区，编译后提供 `libros2_livox.so`。
- `PX4-Autopilot/mid360_px4_demo/env.sh`：统一 source ROS 2、主工作区和 MID360 插件工作区。
- `PX4-Autopilot/mid360_px4_demo/start_fmu_stack.sh`：推荐启动入口，会启动 `MicroXRCEAgent` 和 PX4/Gazebo。
- `PX4-Autopilot/mid360_px4_demo/run_takeoff_demo.sh`：Offboard 起飞、悬停、降落测试入口。

### 2.2 编译和测试入口

完整流程见 [BUILD_AND_TEST.md](./BUILD_AND_TEST.md)，建议按这个顺序执行：

1. 设置路径变量并退出 Conda。
2. 编译主 ROS 2 工作区中的 `px4_msgs`、`livox_ros_driver2` 等依赖。
3. 编译 MID360 Gazebo 插件 `ros2_livox_simulation`。
4. 编译 PX4 SITL。
5. 启动仿真并检查 `/fmu` 话题、点云话题和 Offboard 起飞 demo。

最常用启动命令：

```bash
cd "$PX4_ROOT/mid360_px4_demo"
./start_fmu_stack.sh empty
```

带 Gazebo GUI：

```bash
cd "$PX4_ROOT/mid360_px4_demo"
./start_fmu_stack.sh empty --gui
```

检查和 demo：

```bash
cd "$PX4_ROOT/mid360_px4_demo"
./check_fmu_topics.sh
./run_lidar_demo.sh --duration 5 --min-rate 1
./run_control_interface_demo.sh
./run_takeoff_demo.sh --altitude 0.5 --climb-timeout 30 --hold 5
```

### 2.3 场景选择和切换

启动脚本第一个参数是 Gazebo world 名称，使用 `.world` 文件名去掉后缀。例如 `warehouse.world` 对应：

```bash
cd "$PX4_ROOT/mid360_px4_demo"
./start_fmu_stack.sh warehouse --gui
```

查看当前可用场景：

```bash
ls "$PX4_ROOT/Tools/simulation/gazebo-classic/sitl_gazebo-classic/worlds"
```

当前常用场景：

```text
empty              空场景，适合快速验证
warehouse          仓库货架和箱体场景
rescue_recon_full  救援/侦察综合场景
safe_landing       安全降落测试场景
baylands           户外地形场景
ksql_airport       机场场景
mcmillan_airfield  航场场景
sonoma_raceway     赛道场景
yosemite           山地场景
windy              带风场景
ocean              海面场景
boat               船/海面场景
```

切换场景前先在原仿真终端按 `Ctrl+C` 停止旧实例。同一时间只保留一个 PX4/Gazebo 实例，否则 `start_fmu_stack.sh` 会提示已有仿真正在运行。

### 2.4 运行时注意事项

- 启动仿真的终端必须保持打开。PX4 SITL 或 `MicroXRCEAgent` 停止后，`/fmu` 话题会消失。
- `run_takeoff_demo.sh` 是真实 Offboard 控制测试，会解锁仿真飞机、切到 Offboard、爬升、悬停并发送降落命令。
- 起飞测试里 PX4 使用 NED 坐标，向上爬升时 `vehicle_local_position.z` 会变小，例如目标高度 0.5 m 对应接近 `z=-0.50`。
- 如果更新了 `PX4-Autopilot/msg`，必须同步并重新编译 ROS 2 侧 `px4_msgs`。
- 当前 `PX4-Autopilot` 可作为 VNV 子模块快照使用，不要求它本身一定是独立 Git 仓库。
