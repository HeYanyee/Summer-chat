import 'package:flutter_blue_plus/flutter_blue_plus.dart';

/// 机器人 BLE 常量
/// 来源：SummerRobot host (ESP32S3) NimBLE 从机——
/// 广播服务 0xFFE0。
///   特征 0xFFE1：NOTIFY，机器人 → 手机。载荷首字节为类型：
///     0x01 视频分块（其后为 AA55 帧协议）；0x02 应答文本(UTF-8 JSON)；
///     其它（旧固件无类型头）按视频分块原样处理。
///   特征 0xFFE2：WRITE，手机 → 机器人命令（新固件增加；旧固件无此特征）。
/// 手机端为 Central：扫描 → 连接 → 订阅特征接收推送 / 写命令。
final Guid robotServiceGuid =
    Guid('0000ffe0-0000-1000-8000-00805f9b34fb');
final Guid robotCharGuid = Guid('0000ffe1-0000-1000-8000-00805f9b34fb');
final Guid robotCmdGuid = Guid('0000ffe2-0000-1000-8000-00805f9b34fb');
const String robotDeviceName = 'ESP32S3-Cam';
