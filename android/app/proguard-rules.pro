# flutter_local_notifications：release(R8) 混淆会剥离 Gson 所需的泛型签名，
# 导致 zonedSchedule 注册时 loadScheduledNotifications 抛 "Missing type parameter"。
# 保留 Signature/Annotation 属性与插件类，确保定时通知调度正常工作。
-keepattributes Signature
-keepattributes *Annotation*

-keep class com.dexterous.flutterlocalnotifications.** { *; }
