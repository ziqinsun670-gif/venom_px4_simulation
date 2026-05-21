#!/usr/bin/env python3
import argparse
import math
import time

import rclpy
from px4_msgs.msg import OffboardControlMode
from px4_msgs.msg import TrajectorySetpoint
from px4_msgs.msg import VehicleCommand
from px4_msgs.msg import VehicleCommandAck
from px4_msgs.msg import VehicleLocalPosition
from px4_msgs.msg import VehicleStatus
from rclpy.node import Node
from rclpy.qos import DurabilityPolicy
from rclpy.qos import HistoryPolicy
from rclpy.qos import QoSProfile
from rclpy.qos import ReliabilityPolicy


class OffboardTakeoffDemo(Node):
    def __init__(self, altitude, hold, land, climb_timeout):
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
        self.climb_timeout = climb_timeout
        self.status = None
        self.local_position = None
        self.command_acks = {}
        self.min_z = float("inf")
        self.reached = False

        self.offboard_pub = self.create_publisher(OffboardControlMode, "/fmu/in/offboard_control_mode", qos)
        self.setpoint_pub = self.create_publisher(TrajectorySetpoint, "/fmu/in/trajectory_setpoint", qos)
        self.command_pub = self.create_publisher(VehicleCommand, "/fmu/in/vehicle_command", qos)

        self.create_subscription(VehicleStatus, "/fmu/out/vehicle_status", self.status_cb, qos)
        self.create_subscription(VehicleLocalPosition, "/fmu/out/vehicle_local_position", self.local_position_cb, qos)
        self.create_subscription(VehicleCommandAck, "/fmu/out/vehicle_command_ack", self.command_ack_cb, qos)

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

    def command_ack_cb(self, msg):
        self.command_acks[msg.command] = msg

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
        msg.velocity = [math.nan, math.nan, math.nan]
        msg.acceleration = [math.nan, math.nan, math.nan]
        msg.jerk = [math.nan, math.nan, math.nan]
        msg.yaw = 0.0
        msg.yawspeed = math.nan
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

    def command_result_name(self, result):
        names = {
            VehicleCommandAck.VEHICLE_CMD_RESULT_ACCEPTED: "ACCEPTED",
            VehicleCommandAck.VEHICLE_CMD_RESULT_TEMPORARILY_REJECTED: "TEMPORARILY_REJECTED",
            VehicleCommandAck.VEHICLE_CMD_RESULT_DENIED: "DENIED",
            VehicleCommandAck.VEHICLE_CMD_RESULT_UNSUPPORTED: "UNSUPPORTED",
            VehicleCommandAck.VEHICLE_CMD_RESULT_FAILED: "FAILED",
            VehicleCommandAck.VEHICLE_CMD_RESULT_IN_PROGRESS: "IN_PROGRESS",
            VehicleCommandAck.VEHICLE_CMD_RESULT_CANCELLED: "CANCELLED",
        }
        return names.get(result, str(result))

    def status_summary(self):
        if self.status is None:
            return "status unavailable"
        return (
            f"arming_state={self.status.arming_state}, "
            f"nav_state={self.status.nav_state}, "
            f"failsafe={self.status.failsafe}, "
            f"preflight={self.status.pre_flight_checks_pass}"
        )

    def local_position_summary(self):
        if self.local_position is None:
            return "local_position unavailable"
        return (
            f"x={self.local_position.x:.2f}, "
            f"y={self.local_position.y:.2f}, "
            f"z={self.local_position.z:.2f}, "
            f"xy_valid={self.local_position.xy_valid}, "
            f"z_valid={self.local_position.z_valid}, "
            f"v_xy_valid={self.local_position.v_xy_valid}, "
            f"v_z_valid={self.local_position.v_z_valid}"
        )

    def print_command_ack(self, command, label):
        ack = self.command_acks.get(command)
        if ack is None:
            print(f"  {label} ack: not received")
            return
        print(
            f"  {label} ack: {self.command_result_name(ack.result)} "
            f"(result_param1={ack.result_param1}, result_param2={ack.result_param2})"
        )

    def wait_for_graph(self, timeout):
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            rclpy.spin_once(self, timeout_sec=0.1)
            if (
                self.count_subscribers("/fmu/in/offboard_control_mode") > 0
                and self.count_subscribers("/fmu/in/trajectory_setpoint") > 0
                and self.count_subscribers("/fmu/in/vehicle_command") > 0
            ):
                return True
        return False

    def wait_for_px4(self, timeout):
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            rclpy.spin_once(self, timeout_sec=0.1)
            if self.status is not None and self.local_position is not None:
                return True
        return False

    def wait_for_condition(self, predicate, timeout, tick):
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            tick()
            rclpy.spin_once(self, timeout_sec=0.05)
            time.sleep(0.05)
            if predicate():
                return True
        return False

    def stream_setpoints(self, seconds):
        deadline = time.monotonic() + seconds
        while time.monotonic() < deadline:
            self.publish_offboard()
            self.publish_setpoint()
            rclpy.spin_once(self, timeout_sec=0.05)
            time.sleep(0.05)

    def climb_until_reached(self):
        start = time.monotonic()
        next_report = start
        deadline = start + self.climb_timeout

        while time.monotonic() < deadline:
            self.publish_offboard()
            self.publish_setpoint()
            rclpy.spin_once(self, timeout_sec=0.05)

            now = time.monotonic()
            if now >= next_report:
                current_z = self.local_position.z if self.local_position is not None else float("nan")
                print(f"  climbing: z={current_z:.2f}, target_z={self.target_z:.2f}")
                next_report = now + 2.0

            if self.reached:
                return True

            time.sleep(0.05)

        return False

    def is_offboard(self):
        return self.status is not None and self.status.nav_state == VehicleStatus.NAVIGATION_STATE_OFFBOARD

    def is_armed(self):
        return self.status is not None and self.status.arming_state == VehicleStatus.ARMING_STATE_ARMED

    def run(self, timeout):
        print("PX4 Offboard takeoff demo")
        print(f"  This test arms the vehicle, climbs to about {self.altitude:.1f} m, then lands.")

        if not self.wait_for_graph(timeout):
            print("FAIL: PX4 /fmu/in subscribers were not discovered.")
            print(f"  subscribers /fmu/in/offboard_control_mode: {self.count_subscribers('/fmu/in/offboard_control_mode')}")
            print(f"  subscribers /fmu/in/trajectory_setpoint:   {self.count_subscribers('/fmu/in/trajectory_setpoint')}")
            print(f"  subscribers /fmu/in/vehicle_command:       {self.count_subscribers('/fmu/in/vehicle_command')}")
            return 1

        if not self.wait_for_px4(timeout):
            print("FAIL: did not receive PX4 status/local position.")
            return 1

        print(f"  initial status: {self.status_summary()}")
        print(f"  initial local position: {self.local_position_summary()}")

        print("  streaming setpoints before Offboard mode...")
        self.stream_setpoints(2.0)

        print("  switching to Offboard and arming...")
        offboard_ok = self.wait_for_condition(
            self.is_offboard,
            5.0,
            lambda: (
                self.publish_offboard(),
                self.publish_setpoint(),
                self.publish_command(VehicleCommand.VEHICLE_CMD_DO_SET_MODE, param1=1.0, param2=6.0),
            ),
        )
        self.print_command_ack(VehicleCommand.VEHICLE_CMD_DO_SET_MODE, "set mode")

        arm_ok = self.wait_for_condition(
            self.is_armed,
            5.0,
            lambda: (
                self.publish_offboard(),
                self.publish_setpoint(),
                self.publish_command(VehicleCommand.VEHICLE_CMD_COMPONENT_ARM_DISARM, param1=1.0),
            ),
        )
        self.print_command_ack(VehicleCommand.VEHICLE_CMD_COMPONENT_ARM_DISARM, "arm")

        print(f"  post-arm status: {self.status_summary()}")
        print(f"  post-arm local position: {self.local_position_summary()}")

        if not offboard_ok or not arm_ok:
            print("FAIL: PX4 did not enter Offboard/Armed state.")
            return 2

        print(f"  climbing toward z={self.target_z:.2f} for up to {self.climb_timeout:.1f}s...")
        climb_ok = self.climb_until_reached()

        if climb_ok:
            print(f"  holding target setpoint for {self.hold:.1f}s...")
            self.stream_setpoints(self.hold)
        else:
            current_z = self.local_position.z if self.local_position is not None else float("nan")
            print(f"  climb timeout before target altitude. min_z={self.min_z:.2f}, current_z={current_z:.2f}")

        if self.land_at_end:
            print("  sending land command...")
            self.publish_command(VehicleCommand.VEHICLE_CMD_NAV_LAND)
            self.stream_setpoints(1.0)

        current_z = self.local_position.z if self.local_position is not None else float("nan")
        if climb_ok:
            print(f"PASS: vehicle reached test altitude. min_z={self.min_z:.2f}, current_z={current_z:.2f}")
            return 0

        print(f"FAIL: vehicle did not climb enough. min_z={self.min_z:.2f}, current_z={current_z:.2f}")
        print(f"  final status: {self.status_summary()}")
        print(f"  final local position: {self.local_position_summary()}")
        return 2


def main():
    parser = argparse.ArgumentParser(description="Real PX4 Offboard takeoff demo.")
    parser.add_argument("--altitude", type=float, default=1.0, help="Positive test altitude in meters.")
    parser.add_argument("--hold", type=float, default=8.0, help="Seconds to hold after reaching the target altitude.")
    parser.add_argument("--climb-timeout", type=float, default=30.0, help="Maximum seconds to wait for the climb.")
    parser.add_argument("--timeout", type=float, default=10.0, help="Seconds to wait for PX4 topics.")
    parser.add_argument("--no-land", action="store_true", help="Do not send land at the end.")
    args = parser.parse_args()

    rclpy.init()
    node = OffboardTakeoffDemo(args.altitude, args.hold, not args.no_land, args.climb_timeout)
    try:
        return node.run(args.timeout)
    finally:
        node.destroy_node()
        rclpy.shutdown()


if __name__ == "__main__":
    raise SystemExit(main())
