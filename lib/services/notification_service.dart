import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// 本地通知服务：封装 flutter_local_notifications。
/// 定时器触发（应用在后台/进程被杀）时向系统发送通知。
///
/// - [showReminder]：即时通知（引擎存活时，Timer 到点调用）；
/// - [zonedScheduleReminder]：系统级定时通知（AlarmManager 调度，
///   应用在后台或进程被杀时也能触发，作为跨重启/后台的可靠通知源）。
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  // Channel importance is immutable after creation on Android. The versioned
  // id also repairs installs where the original channel was created silently.
  static const String _channelId = 'summer_reminder_v2';
  static const String _channelName = '定时提醒';
  static const String _channelDescription = 'AI 定时器到点后的主动提醒';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  /// 初始化插件、通知渠道与时区数据（Android 8+ 渠道必需）
  Future<void> initialize() async {
    if (_initialized) return;

    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Shanghai'));

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelId,
            _channelName,
            description: _channelDescription,
            importance: Importance.high,
          ),
        );

    _initialized = true;
  }

  /// 请求通知权限（Android 13+ POST_NOTIFICATIONS；iOS 首次）
  Future<bool> requestPermissions() async {
    await initialize();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
    final androidGranted = await android ?? true;
    final iosGranted = await ios ?? true;
    return androidGranted && iosGranted;
  }

  /// 发送一条即时本地通知（heads-up 弹窗 + 声音 + 锁屏显示）
  Future<void> showReminder({
    required int id,
    required String title,
    required String body,
  }) async {
    await initialize();
    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      visibility: NotificationVisibility.public,
      category: AndroidNotificationCategory.reminder,
    );
    const iosDetails = DarwinNotificationDetails();
    await _plugin.show(
      id,
      title,
      body,
      const NotificationDetails(android: androidDetails, iOS: iosDetails),
    );
  }

  /// 调度一条系统级定时通知（AlarmManager，后台/进程被杀仍触发）。
  /// 仅 Android / iOS 支持；其他平台（如 Windows）静默跳过。
  Future<void> zonedScheduleReminder({
    required int id,
    required String title,
    required String body,
    required DateTime triggerAt,
    String? payload,
  }) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    await initialize();
    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      visibility: NotificationVisibility.public,
      category: AndroidNotificationCategory.reminder,
    );
    const iosDetails = DarwinNotificationDetails();
    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        // 用 UTC 绝对时刻调度，避免设备时区与 tz.local 不一致导致时间错位
        tz.TZDateTime.from(triggerAt.toUtc(), tz.UTC),
        const NotificationDetails(android: androidDetails, iOS: iosDetails),
        // 精确调度（不显示闹钟图标）：后台/Doze 下尽量按时触发，
        // 但 ColorOS 等 ROM 的深度休眠可能延迟数分钟（需在系统设置
        // 中关闭后台冻结/深度休眠以获得准时触发）
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: payload,
      );
      debugPrint('定时通知已调度: id=$id, at=${triggerAt.toLocal()}');
    } catch (e) {
      debugPrint('定时通知调度失败: id=$id, $e');
      rethrow;
    }
  }

  /// 取消一条（已调度的或已显示的）通知
  Future<void> cancelReminder(int id) async {
    await _plugin.cancel(id);
  }

  /// 查询系统当前已调度的定时通知数量（用于验证 zonedSchedule 注册成功）
  Future<int> pendingCount() async {
    try {
      final pending = await _plugin.pendingNotificationRequests();
      return pending.length;
    } catch (e) {
      debugPrint('查询待调度通知失败: $e');
      return 0;
    }
  }
}
