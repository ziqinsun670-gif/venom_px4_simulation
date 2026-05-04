#!/usr/bin/env python3
import argparse
import time

import rclpy
from px4_msgs.msg import OffboardControlMode
from px4_msgs.msg import TrajectorySetpoint
from px4_msgs.msg import VehicleCommand
from px4_msgs.msg import VehicleLocalPosition
from px4_msgs.msg import VehicleStatus
from rclpy.node import Node
from rclpy.qos import DurabilityPolicy
from rclpy.qos import HistoryPolicy
from rclpy.qos import QoSProfile
from rclpy.qos import ReliabilityPolicy


class ControlInterfaceDemo(Node):
    def __init__(self):
        super().__init__("px4_control_interface_demo")
        qos = QoSProfile(
            reliability=ReliabilityPolicy.BEST_EFFORT,
            durability=DurabilityPolicy.VOLATILE,
            history=HistoryPolicy.KEEP_LAST,
            depth=10,
        )

        self.status = None
        self.local_position = None
        self.status_count = 0
        self.local_position_count = 0

        self.offboard_pub = self.create_publisher(OffboardControlMode, "/fmu/in/offboard_control_mode", qos)
        self.setpoint_pub = self.create_publisher(TrajectorySetpoint, "/fmu/in/trajectory_setpoint", qos)
        self.command_pub = self.create_publisher(VehicleCommand, "/fmu/in/vehicle_command", qos)

        self.create_subscription(VehicleStatus, "/fmu/out/vehicle_status", self.status_cb, qos)
        self.create_subscription(VehicleLocalPosition, "/fmu/out/vehicle_local_position", self.local_position_cb, qos)

    def now_us(self):
        return int(self.get_clock().now().nanoseconds / 1000)

    def status_cb(self, msg):
        self.status = msg
        self.status_count += 1

    def local_position_cb(self, msg):
        self.local_position = msg
        self.local_position_count += 1

    def publish_safe_setpoint(self):
        mode = OffboardControlMode()
        mode.position = True
        mode.velocity = False
        mode.acceleration = False
        mode.attitude = False
        mode.body_rate = False
        mode.timestamp = self.now_us()
        self.offboard_pub.publish(mode)

        setpoint = TrajectorySetpoint()
        setpoint.position = [0.0, 0.0, -1.0]
        setpoint.yaw = 0.0
        setpoint.timestamp = self.now_us()
        self.setpoint_pub.publish(setpoint)

    def wait_for_graph(self, timeout):
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            rclpy.spin_once(self, timeout_sec=0.1)
            if self.graph_ok():
                return True
        return False

    def graph_ok(self):
        return (
            self.count_subscribers("/fmu/in/offboard_control_mode") > 0
            and self.count_subscribers("/fmu/in/trajectory_setpoint") > 0
            and self.count_subscribers("/fmu/in/vehicle_command") > 0
        )

    def run(self, timeout, publish_seconds):
        print("PX4 control interface demo")
        print("  This dry run does not arm and does not change flight mode.")

        graph_ready = self.wait_for_graph(timeout)

        start = time.monotonic()
        while time.monotonic() - start < publish_seconds:
            self.publish_safe_setpoint()
            rclpy.spin_once(self, timeout_sec=0.05)
            time.sleep(0.05)

        print(f"  subscribers /fmu/in/offboard_control_mode: {self.count_subscribers('/fmu/in/offboard_control_mode')}")
        print(f"  subscribers /fmu/in/trajectory_setpoint:   {self.count_subscribers('/fmu/in/trajectory_setpoint')}")
        print(f"  subscribers /fmu/in/vehicle_command:       {self.count_subscribers('/fmu/in/vehicle_command')}")
        print(f"  received /fmu/out/vehicle_status:          {self.status_count}")
        print(f"  received /fmu/out/vehicle_local_position:  {self.local_position_count}")

        if self.status is not None:
            print(
                "  px4 status: "
                f"arming_state={self.status.arming_state}, "
                f"nav_state={self.status.nav_state}, "
                f"failsafe={self.status.failsafe}, "
                f"preflight={self.status.pre_flight_checks_pass}"
            )

        if graph_ready and self.status_count > 0 and self.local_position_count > 0:
            print("PASS: PX4 ROS 2 control topics are connected.")
            return 0

        print("FAIL: PX4 control interface is not fully connected.")
        print("Hint: start MicroXRCEAgent, start PX4 SITL, then retry.")
        return 1


def main():
    parser = argparse.ArgumentParser(description="Dry-run PX4 ROS 2 control interface demo.")
    parser.add_argument("--timeout", type=float, default=10.0, help="Seconds to wait for PX4 graph discovery.")
    parser.add_argument("--publish-seconds", type=float, default=3.0, help="Seconds to stream safe setpoints.")
    args = parser.parse_args()

    rclpy.init()
    node = ControlInterfaceDemo()
    try:
        return node.run(args.timeout, args.publish_seconds)
    finally:
        node.destroy_node()
        rclpy.shutdown()


if __name__ == "__main__":
    raise SystemExit(main())
