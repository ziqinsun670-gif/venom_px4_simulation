# MID360 PX4 Demo

This folder contains small ROS 2 demos for checking:

- MID360 lidar output on `/scan_PointCloud2` and optionally `/scan`
- PX4 ROS 2 control topic connectivity on `/fmu/in/*` and `/fmu/out/*`
- Real Offboard takeoff control in simulation

Start the required processes first.

Recommended single-command starter:

```bash
cd ~/Desktop/PX4-Autopilot/mid360_px4_demo
./start_fmu_stack.sh empty
```

Keep that terminal open. `/fmu` topics are created by PX4's `uxrce_dds_client` through `MicroXRCEAgent`, so they disappear when PX4 SITL or the agent stops.

With Gazebo GUI:

```bash
./start_fmu_stack.sh empty --gui
```

Check that `/fmu` topics are alive:

```bash
./check_fmu_topics.sh
```

Manual startup is also possible.

Terminal 1:

```bash
MicroXRCEAgent udp4 -p 8888
```

Terminal 2:

```bash
cd ~/Desktop/PX4-Autopilot
HEADLESS=1 make px4_sitl_default gazebo-classic_iris_mid360
```

Run dry demos:

```bash
cd ~/Desktop/PX4-Autopilot/mid360_px4_demo
./run_dry_demos.sh
```

Run only lidar:

```bash
./run_lidar_demo.sh --duration 5 --min-rate 1
```

Run only control interface dry check:

```bash
./run_control_interface_demo.sh
```

Run real Offboard takeoff test:

```bash
./run_takeoff_demo.sh --altitude 1.0 --hold 8
```

The takeoff demo arms the simulated vehicle, switches to Offboard mode, climbs to about 1 m, then sends land.
