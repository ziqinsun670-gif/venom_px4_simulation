# 编译、启动与测试细节

本文记录 `venom_px4_simulation` 的完整命令。主 README 负责说明拉取、依赖和目录布局；这里负责可执行流程。

## 1. 设置路径变量

### 1.1 VNV 工作区模式

从 `Venom_VNV` 仓库根目录执行：

```bash
cd /path/to/venom_ws/src/Venom_VNV

export VENOM_VNV_ROOT="$(pwd)"
export VENOM_WS="$(cd "${VENOM_VNV_ROOT}/../.." && pwd)"
export SIM_ROOT="${VENOM_VNV_ROOT}/simulation/venom_px4_simulation"
export PX4_ROOT="${SIM_ROOT}/PX4-Autopilot"
export MID360_ROS2_WS="${SIM_ROOT}/mid360_sim_ws/src/fast_lio2_ego_planner_gazebo_mid360_sim/ros2_ws"
export PX4_ROS_WS="${VENOM_WS}"
export PX4_MSGS_DIR="${VENOM_VNV_ROOT}/driver/venom_px4_bridge/px4_msgs"
```

### 1.2 独立目录模式

如果没有使用完整 VNV 工作区，按自己的目录修改第一行：

```bash
export PX4_SIM_ENV="${HOME}/venom_px4_sim_env"

export SIM_ROOT="${PX4_SIM_ENV}/venom_px4_simulation"
export PX4_ROOT="${SIM_ROOT}/PX4-Autopilot"
export MID360_ROS2_WS="${SIM_ROOT}/mid360_sim_ws/src/fast_lio2_ego_planner_gazebo_mid360_sim/ros2_ws"
export PX4_ROS_WS="${PX4_SIM_ENV}/px4_ros_ws"
export PX4_MSGS_DIR="${PX4_ROS_WS}/src/venom_px4_bridge/px4_msgs"

# 如果 MID360 插件工作区不在本包默认位置，再打开这一行。
# export MID360_SIM_WS_OVERRIDE="/path/to/mid360/ros2_ws"
```

## 2. 准备干净的 ROS 2 编译环境

ROS 2 消息生成依赖系统 Python 里的 `em`/`empy` 等模块。若 Conda 抢占了 `python3`，常见现象是 `px4_msgs` 第一次编译失败。

```bash
# 没有启用 Conda 时，这行会被安静跳过。
conda deactivate 2>/dev/null || true

# 如果 PATH 里仍然有 miniconda3，可以临时移除。
PATH_CLEAN="$(printf "%s" "$PATH" | tr ":" "\n" | grep -v "miniconda3" | paste -sd: -)"
export PATH="$PATH_CLEAN"

unset PYTHONHOME PYTHONPATH CONDA_PREFIX CONDA_DEFAULT_ENV CONDA_PROMPT_MODIFIER
export PYTHON_EXECUTABLE=/usr/bin/python3
export Python3_EXECUTABLE=/usr/bin/python3

source /opt/ros/humble/setup.bash
```

确认当前 Python：

```bash
which python3
python3 -c "import em; print('empy ok')"
```

## 3. 编译 ROS 2 依赖工作区

### 3.1 安装 Livox-SDK2

如果只跑 Gazebo 虚拟 MID360，核心是 `ros2_livox_simulation`；如果还要编译或使用真实 Livox 驱动，先安装 `Livox-SDK2`。

VNV 工作区示例：

```bash
export LIVOX_SDK2_ROOT="${VENOM_VNV_ROOT}/driver/Livox-SDK2"

cd "$LIVOX_SDK2_ROOT"
mkdir -p build
cd build
cmake ..
make -j"$(nproc)"
sudo make install
sudo ldconfig
```

独立目录示例：

```bash
export LIVOX_SDK2_ROOT="${PX4_SIM_ENV}/third_party/Livox-SDK2"

cd "$LIVOX_SDK2_ROOT"
mkdir -p build
cd build
cmake ..
make -j"$(nproc)"
sudo make install
sudo ldconfig
```

### 3.2 编译 `px4_msgs`、`livox_ros_driver2` 等包

`px4_msgs` 必须匹配当前 `PX4-Autopilot/msg`。如果更新过 PX4 消息定义，先同步到 ROS 2 侧消息包：

```bash
rsync -a --delete "${PX4_ROOT}/msg/" "${PX4_MSGS_DIR}/msg/"
```

然后编译 ROS 2 工作区：

```bash
source /opt/ros/humble/setup.bash

cd "$PX4_ROS_WS"
rosdep install -r --from-paths src --ignore-src --rosdistro humble -y

PYTHON_EXECUTABLE=/usr/bin/python3 Python3_EXECUTABLE=/usr/bin/python3 \
colcon build --symlink-install \
  --packages-up-to px4_msgs livox_ros_driver2 \
  --cmake-args -DPython3_EXECUTABLE=/usr/bin/python3

source "${PX4_ROS_WS}/install/setup.bash"
```

如果需要 VNV 的 PX4 桥接包，也一起编译：

```bash
cd "$PX4_ROS_WS"
PYTHON_EXECUTABLE=/usr/bin/python3 Python3_EXECUTABLE=/usr/bin/python3 \
colcon build --symlink-install \
  --packages-up-to venom_px4_bridge \
  --cmake-args -DPython3_EXECUTABLE=/usr/bin/python3

source "${PX4_ROS_WS}/install/setup.bash"
```

如果要运行 PX4 官方 ROS 2 示例，再编译 `px4_ros_com`：

```bash
cd "$PX4_ROS_WS"
PYTHON_EXECUTABLE=/usr/bin/python3 Python3_EXECUTABLE=/usr/bin/python3 \
colcon build --symlink-install \
  --packages-up-to px4_ros_com \
  --cmake-args -DPython3_EXECUTABLE=/usr/bin/python3

source "${PX4_ROS_WS}/install/setup.bash"
```

## 4. 编译 MID360 Gazebo 插件

PX4 的 `iris_mid360` 模型加载的是 `ros2_livox_simulation` 生成的 `libros2_livox.so`。如果这个库没编译出来，Gazebo 会找不到 MID360 插件。

```bash
source /opt/ros/humble/setup.bash
source "${PX4_ROS_WS}/install/setup.bash"

cd "$MID360_ROS2_WS"
rosdep install -r --from-paths src --ignore-src --rosdistro humble -y

PYTHON_EXECUTABLE=/usr/bin/python3 Python3_EXECUTABLE=/usr/bin/python3 \
colcon build --symlink-install \
  --packages-select ros2_livox_simulation \
  --cmake-args -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF -DPython3_EXECUTABLE=/usr/bin/python3

source "${MID360_ROS2_WS}/install/setup.bash"
```

确认插件文件存在：

```bash
test -f "${MID360_ROS2_WS}/install/ros2_livox_simulation/lib/libros2_livox.so"
```

## 5. 编译 PX4 SITL

首次使用 PX4 前安装系统依赖：

```bash
cd "$PX4_ROOT"
bash Tools/setup/ubuntu.sh
```

编译 PX4：

```bash
source /opt/ros/humble/setup.bash
source "${PX4_ROS_WS}/install/setup.bash"
source "${MID360_ROS2_WS}/install/setup.bash"

cd "$PX4_ROOT"
make px4_sitl_default
```

只检查构建入口、不真正启动 Gazebo：

```bash
cd "$PX4_ROOT/mid360_px4_demo"
DONT_RUN=1 ./start_fmu_stack.sh empty
```

## 6. 启动仿真

推荐使用封装脚本。它会 source `env.sh`、启动 `MicroXRCEAgent udp4 -p 8888`，并调用 PX4/Gazebo Classic 的 `iris_mid360` 目标。

无 GUI：

```bash
cd "$PX4_ROOT/mid360_px4_demo"
./start_fmu_stack.sh empty
```

带 Gazebo GUI：

```bash
cd "$PX4_ROOT/mid360_px4_demo"
./start_fmu_stack.sh empty --gui
```

保持这个终端运行。PX4 SITL 或 `MicroXRCEAgent` 停止后，`/fmu` 话题会消失。

## 7. 场景选择

查看可用 `.world` 文件：

```bash
ls "$PX4_ROOT/Tools/simulation/gazebo-classic/sitl_gazebo-classic/worlds"
```

启动脚本的第一个参数是 world 文件名去掉 `.world` 后缀：

```bash
cd "$PX4_ROOT/mid360_px4_demo"

./start_fmu_stack.sh empty --gui
./start_fmu_stack.sh warehouse --gui
./start_fmu_stack.sh rescue_recon_full --gui
./start_fmu_stack.sh safe_landing --gui
```

当前场景包括：

```text
baylands
boat
empty
hippocampus
iris_irlock
ksql_airport
mcmillan_airfield
ocean
rescue_recon_full
safe_landing
sonoma_raceway
typhoon_h480
warehouse
windy
yosemite
```

切换场景前先按 `Ctrl+C` 停止上一轮仿真。同一时间只保留一个 PX4/Gazebo 实例。

只想预览场景、不启动 PX4 时：

```bash
cd "$PX4_ROOT"
source Tools/simulation/gazebo-classic/setup_gazebo.bash "$(pwd)" "$(pwd)/build/px4_sitl_default"
gazebo Tools/simulation/gazebo-classic/sitl_gazebo-classic/worlds/warehouse.world
```

## 8. 检查话题和运行 demo

另开一个终端，重新设置路径变量并 source 工作区：

```bash
source /opt/ros/humble/setup.bash
source "${PX4_ROS_WS}/install/setup.bash"
source "${MID360_ROS2_WS}/install/setup.bash"

cd "$PX4_ROOT/mid360_px4_demo"
```

检查 `/fmu` 控制话题：

```bash
./check_fmu_topics.sh
ros2 topic echo --once /fmu/out/vehicle_status
ros2 topic echo --once /fmu/out/vehicle_local_position
```

检查 MID360 点云：

```bash
./run_lidar_demo.sh --duration 5 --min-rate 1
```

检查 ROS 2 控制接口：

```bash
./run_control_interface_demo.sh
```

执行真实 Offboard 起飞测试：

```bash
./run_takeoff_demo.sh --altitude 0.5 --climb-timeout 30 --hold 5
```

成功时会看到类似：

```text
PASS: vehicle reached test altitude.
```

`--altitude` 是目标爬升高度，`--climb-timeout` 是等待达到目标高度的最长时间，`--hold` 是到达目标后继续悬停的时间。PX4 本地位置使用 NED 坐标，飞机向上飞时 `z` 会变小。

## 9. 手动启动方式

一般不需要手动拆开启动；只有排查问题时使用。

终端 1：

```bash
MicroXRCEAgent udp4 -p 8888
```

终端 2：

```bash
source /opt/ros/humble/setup.bash
source "${PX4_ROS_WS}/install/setup.bash"
source "${MID360_ROS2_WS}/install/setup.bash"

cd "$PX4_ROOT"
HEADLESS=1 make px4_sitl_default gazebo-classic_iris_mid360
```

指定场景：

```bash
cd "$PX4_ROOT"
HEADLESS=1 make px4_sitl_default gazebo-classic_iris_mid360__warehouse
```

## 10. 常见问题

### 10.1 `MicroXRCEAgent: command not found`

先确认：

```bash
command -v MicroXRCEAgent
```

如果系统没有安装，可以按 Micro XRCE-DDS Agent 的源码方式安装：

```bash
mkdir -p "${HOME}/deps"
cd "${HOME}/deps"
git clone https://github.com/eProsima/Micro-XRCE-DDS-Agent.git

cd Micro-XRCE-DDS-Agent
mkdir -p build
cd build
cmake ..
make -j"$(nproc)"
sudo make install
sudo ldconfig
```

### 10.2 找不到 `libros2_livox.so`

说明 MID360 Gazebo 插件没有编译，或者脚本找错了工作区。先重新编译：

```bash
cd "$MID360_ROS2_WS"
source /opt/ros/humble/setup.bash
source "${PX4_ROS_WS}/install/setup.bash"

PYTHON_EXECUTABLE=/usr/bin/python3 Python3_EXECUTABLE=/usr/bin/python3 \
colcon build --symlink-install \
  --packages-select ros2_livox_simulation \
  --cmake-args -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF -DPython3_EXECUTABLE=/usr/bin/python3
```

如果插件工作区在别处，启动前设置：

```bash
export MID360_SIM_WS_OVERRIDE="/path/to/mid360/ros2_ws"
```

### 10.3 `/fmu` 话题不存在

`/fmu` 话题只在 PX4 SITL 和 `MicroXRCEAgent` 正在运行时存在。保持启动仿真的终端打开，然后在另一个终端检查：

```bash
ros2 topic list --no-daemon | grep '^/fmu/'
```

如果没有任何 `/fmu` 话题，检查启动终端里 `MicroXRCEAgent udp4 -p 8888` 是否启动成功。

### 10.4 `invalid data size` 或 `string data is not null-terminated`

通常是 `px4_msgs` 与当前 `PX4-Autopilot/msg` 不匹配，或者旧的 PX4/Gazebo/Agent 进程还在使用旧消息。处理顺序：

```bash
# 先停止旧仿真终端，确认没有残留进程。
pgrep -af "px4|gzserver|gzclient|MicroXRCEAgent|sitl_run"

# 如果确认这些 PID 都是本次仿真残留，再手动 kill 对应 PID。
```

然后同步并重编 `px4_msgs`：

```bash
rsync -a --delete "${PX4_ROOT}/msg/" "${PX4_MSGS_DIR}/msg/"

cd "$PX4_ROS_WS"
source /opt/ros/humble/setup.bash

PYTHON_EXECUTABLE=/usr/bin/python3 Python3_EXECUTABLE=/usr/bin/python3 \
colcon build --symlink-install \
  --packages-select px4_msgs \
  --cmake-args -DPython3_EXECUTABLE=/usr/bin/python3
```

### 10.5 `ERROR: PX4/Gazebo already appears to be running`

说明已有 PX4 或 Gazebo 进程。先回到原仿真终端按 `Ctrl+C`。如果找不到原终端，先列出进程：

```bash
pgrep -af "px4|gzserver|gzclient|gz model|sitl_run|ninja"
```

确认 PID 属于本次仿真后再停止。

### 10.6 `YOU HAVE TO USE GIT TO DOWNLOAD THIS REPOSITORY`

这是 PX4 原生 Makefile 对 `.git` 目录的检查。当前包里的 PX4 可作为 VNV 子模块快照使用，不要求 `PX4-Autopilot` 自身一定有独立 `.git` 目录；如果仍然看到该错误，通常是启动到了旧的未修改 PX4 树，或没有使用当前 `simulation/venom_px4_simulation/PX4-Autopilot`。

### 10.7 colcon 显示 `stderr output`

`Summary` 中出现 `had stderr output` 不一定代表失败，很多包会把 warning 打到 stderr。以 `Finished <<< package_name` 和最终退出码为准。若某个包真正失败，优先查看 `log/latest_build/<package>/stderr.log`。
