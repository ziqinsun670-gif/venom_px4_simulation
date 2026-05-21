# MID360 PX4 Demo

这个目录提供一组轻量 ROS 2 demo，用来检查：

- MID360 点云输出：`/scan_PointCloud2`，以及可选的 `/scan`
- PX4 ROS 2 控制话题：`/fmu/in/*`、`/fmu/out/*`
- 仿真中的 Offboard 起飞控制链路

## 启动

推荐使用一条命令启动 PX4 SITL、Gazebo Classic 和 `MicroXRCEAgent`：

```bash
cd /path/to/venom_ws/src/Venom_VNV/simulation/venom_px4_simulation/PX4-Autopilot/mid360_px4_demo
./start_fmu_stack.sh empty
```

带 Gazebo GUI：

```bash
./start_fmu_stack.sh empty --gui
```

切换场景时，把 `empty` 换成 world 名称即可，不要带 `.world` 后缀：

```bash
./start_fmu_stack.sh warehouse --gui
./start_fmu_stack.sh rescue_recon_full --gui
./start_fmu_stack.sh safe_landing --gui
```

可用场景文件在：

```bash
ls ../Tools/simulation/gazebo-classic/sitl_gazebo-classic/worlds
```

常用场景包括 `empty`、`warehouse`、`rescue_recon_full`、`safe_landing`、`baylands`、`ksql_airport`、`mcmillan_airfield`、`sonoma_raceway`、`yosemite`、`windy`、`ocean`、`boat`。

保持该终端运行。`/fmu` 话题由 PX4 的 `uxrce_dds_client` 通过 `MicroXRCEAgent` 创建，PX4 SITL 或 Agent 退出后话题会消失。

## 检查话题

```bash
./check_fmu_topics.sh
```

## Demo

运行干跑检查：

```bash
./run_dry_demos.sh
```

只检查雷达：

```bash
./run_lidar_demo.sh --duration 5 --min-rate 1
```

只检查控制接口：

```bash
./run_control_interface_demo.sh
```

执行真实 Offboard 起飞测试：

```bash
./run_takeoff_demo.sh --altitude 1.0 --climb-timeout 30 --hold 8
```

起飞 demo 会解锁仿真飞机、切换到 Offboard 模式，最多等待 `--climb-timeout` 秒爬升到目标高度；到达后用 `--hold` 指定悬停秒数，然后发送降落命令。




## 手动启动

终端 1：

```bash
MicroXRCEAgent udp4 -p 8888
```

终端 2：

```bash
cd /path/to/venom_ws/src/Venom_VNV

export VENOM_VNV_ROOT="$(pwd)"
export VENOM_WS="$(cd "$VENOM_VNV_ROOT/../.." && pwd)"
export PX4_ROOT="$VENOM_VNV_ROOT/simulation/venom_px4_simulation/PX4-Autopilot"

cd "$PX4_ROOT"
source /opt/ros/humble/setup.bash
source "$VENOM_WS/install/setup.bash"
HEADLESS=1 make px4_sitl_default gazebo-classic_iris_mid360
```
