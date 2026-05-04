#!/usr/bin/env python3
import argparse
import time

import rclpy
from rclpy.node import Node
from rclpy.qos import DurabilityPolicy
from rclpy.qos import HistoryPolicy
from rclpy.qos import QoSProfile
from rclpy.qos import ReliabilityPolicy
from sensor_msgs.msg import PointCloud2

try:
    from livox_ros_driver2.msg import CustomMsg
except Exception:
    CustomMsg = None


class LidarDemo(Node):
    def __init__(self):
        super().__init__("mid360_lidar_demo")
        qos = QoSProfile(
            reliability=ReliabilityPolicy.BEST_EFFORT,
            durability=DurabilityPolicy.VOLATILE,
            history=HistoryPolicy.KEEP_LAST,
            depth=10,
        )

        self.pc2_count = 0
        self.pc2_last_points = 0
        self.custom_count = 0
        self.custom_last_points = 0

        self.create_subscription(PointCloud2, "/scan_PointCloud2", self.pc2_cb, qos)

        if CustomMsg is not None:
            self.create_subscription(CustomMsg, "/scan", self.custom_cb, qos)

    def pc2_cb(self, msg):
        self.pc2_count += 1
        self.pc2_last_points = int(msg.width * msg.height)

    def custom_cb(self, msg):
        self.custom_count += 1
        self.custom_last_points = int(msg.point_num)


def main():
    parser = argparse.ArgumentParser(description="MID360 lidar topic demo.")
    parser.add_argument("--duration", type=float, default=5.0, help="Measurement duration in seconds.")
    parser.add_argument("--min-rate", type=float, default=1.0, help="Minimum accepted message rate.")
    parser.add_argument(
        "--require-custom",
        action="store_true",
        help="Also require /scan livox_ros_driver2/msg/CustomMsg.",
    )
    args = parser.parse_args()

    rclpy.init()
    node = LidarDemo()
    start = time.monotonic()

    try:
        while time.monotonic() - start < args.duration:
            rclpy.spin_once(node, timeout_sec=0.1)
    finally:
        elapsed = max(time.monotonic() - start, 1e-6)

    pc2_rate = node.pc2_count / elapsed
    custom_rate = node.custom_count / elapsed

    print("MID360 lidar demo result")
    print(f"  /scan_PointCloud2: {node.pc2_count} msgs, {pc2_rate:.2f} Hz, points={node.pc2_last_points}")

    custom_ok = True
    if CustomMsg is None:
        print("  /scan: CustomMsg type is not available in this shell")
        custom_ok = not args.require_custom
    else:
        print(f"  /scan:             {node.custom_count} msgs, {custom_rate:.2f} Hz, points={node.custom_last_points}")
        custom_ok = (not args.require_custom) or (custom_rate >= args.min_rate and node.custom_last_points > 0)

    pc2_ok = pc2_rate >= args.min_rate and node.pc2_last_points > 0

    node.destroy_node()
    rclpy.shutdown()

    if pc2_ok and custom_ok:
        print("PASS: lidar interface is publishing valid data.")
        return 0

    print("FAIL: lidar data is missing, too slow, or has zero points.")
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
