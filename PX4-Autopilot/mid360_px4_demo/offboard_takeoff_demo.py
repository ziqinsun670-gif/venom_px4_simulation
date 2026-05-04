#!/usr/bin/env python3
import argparse
import math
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


class OffboardTakeoffDemo(Node):
    def __init__(self, altitude, hold, land):
        super().__init__("px4_offboard_takeoff_demo")
        qos = QoSProfile(
            reliability=ReliabilityPolicy.BEST_EFFORT,
            durability=DurabilityPolicy.VOLATILE,
            history=HistoryPolicy.KEEP_LAST,
            depth=10,
        )

        self.altitude = abs(altitude)
        self.target_z = -self.altitude
        self.hold = hold
        self.land_at_end = land
        self.status = None
        self.local_position = None
        self.min_z = float("inf")
        self.reached = False

        self.offboard_pub = self.create_publisher(OffboardControlMode, "/fmu/in/offboard_control_mode", qos)
        self.setpoint_pub = self.create_publisher(TrajectorySetpoint, "/fmu/in/trajectory_setpoint", qos)
        self.command_pub = self.create_publisher(VehicleCommand, "/fmu/in/vehicle_command", qos)

        self.create_subscription(VehicleStatus, "/fmu/out/vehicle_status", self.status_cb, qos)
        self.create_subscription(VehicleLocalPosition, "/fmu/out/vehicle_local_position", self.local_position_cb, qos)

    def now_us(self):
        return int(self.get_clock().now().nanoseconds / 1000)

    def status_cb(self, msg):
        self.status = msg

    def local_position_cb(self, msg):
        self.local_position = msg
        if math.isfinite(msg.z):
            self.min_z = min(self.min_z, msg.z)
            if msg.z <= self.target_z * 0.75:
                self.reached = True

    def publish_offboard(self):
        msg = OffboardControlMode()
        msg.position = True
        msg.velocity = False
        msg.acceleration = False
        msg.attitude = False
        msg.body_rate = False
        msg.timestamp = self.now_us()
        self.offboard_pub.publish(msg)

    def publish_setpoint(self):
        msg = TrajectorySetpoint()
        msg.position = [0.0, 0.0, self.target_z]
        msg.yaw = 0.0
        msg.timestamp = self.now_us()
        self.setpoint_pub.publish(msg)

    def publish_command(self, command, **params):
        msg = VehicleCommand()
        msg.command = command
        msg.param1 = float(params.get("param1", 0.0))
        msg.param2 = float(params.get("param2", 0.0))
        msg.param3 = float(params.get("param3", 0.0))
        msg.param4 = float(params.get("param4", 0.0))
        msg.param5 = float(params.get("param5", 0.0))
        msg.param6 = float(params.get("param6", 0.0))
        msg.param7 = float(params.get("param7", 0.0))
        msg.target_system = 1
        msg.target_component = 1
        msg.source_system = 1
        msg.source_component = 1
        msg.from_external = True
        msg.timestamp = self.now_us()
        self.command_pub.publish(msg)

    def wait_for_px4(self, timeout):
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            rclpy.spin_once(self, timeout_sec=0.1)
            if self.status is not None and self.local_position is not None:
                return True
        return False

    def stream_setpoints(self, seconds):
        deadline = time.monotonic() + seconds
        while time.monotonic() < deadline:
            self.publish_offboard()
            self.publish_setpoint()
            rclpy.spin_once(self, timeout_sec=0.05)
            time.sleep(0.05)

    def run(self, timeout):
        print("PX4 Offboard takeoff demo")
        print(f"  This test arms the vehicle, climbs to about {self.altitude:.1f} m, then lands.")

        if not self.wait_for_px4(timeout):
            print("FAIL: did not receive PX4 status/local position.")
            return 1

        print("  streaming setpoints before Offboard mode...")
        self.stream_setpoints(2.0)

        print("  switching to Offboard and arming...")
        self.publish_command(VehicleCommand.VEHICLE_CMD_DO_SET_MODE, param1=1.0, param2=6.0)
        self.publish_command(VehicleCommand.VEHICLE_CMD_COMPONENT_ARM_DISARM, param1=1.0)

        self.stream_setpoints(self.hold)

        if self.land_at_end:
            print("  sending land command...")
            self.publish_command(VehicleCommand.VEHICLE_CMD_NAV_LAND)
            self.stream_setpoints(1.0)

        current_z = self.local_position.z if self.local_position is not None else float("nan")
        if self.reached:
            print(f"PASS: vehicle reached test altitude. min_z={self.min_z:.2f}, current_z={current_z:.2f}")
            return 0

        print(f"FAIL: vehicle did not climb enough. min_z={self.min_z:.2f}, current_z={current_z:.2f}")
        return 2


def main():
    parser = argparse.ArgumentParser(description="Real PX4 Offboard takeoff demo.")
    parser.add_argument("--altitude", type=float, default=1.0, help="Positive test altitude in meters.")
    parser.add_argument("--hold", type=float, default=8.0, help="Seconds to hold the Offboard setpoint.")
    parser.add_argument("--timeout", type=float, default=10.0, help="Seconds to wait for PX4 topics.")
    parser.add_argument("--no-land", action="store_true", help="Do not send land at the end.")
    args = parser.parse_args()

    rclpy.init()
    node = OffboardTakeoffDemo(args.altitude, args.hold, not args.no_land)
    try:
        return node.run(args.timeout)
    finally:
        node.destroy_node()
        rclpy.shutdown()


if __name__ == "__main__":
    raise SystemExit(main())
