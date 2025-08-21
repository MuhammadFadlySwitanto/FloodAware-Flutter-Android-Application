import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:get/get.dart';

class NotificationService extends GetxService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();
  
  static Future<void> init() async {
    // Android initialization
    const android = AndroidInitializationSettings('@mipmap/floodicon');
    
    // iOS initialization
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    
    const initializationSettings = InitializationSettings(
      android: android,
      iOS: ios,
    );
    
    await _notificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        // Handle notification tap
        if (response.payload == 'maintenance') {
          Get.toNamed('/maintenance-todo');
        }
      },
    );
    
    // Create notification channels for Android
    await _createNotificationChannels();
    
    // Request permissions
    await _requestPermissions();
  }
  
  static Future<void> _createNotificationChannels() async {
    // Create Flood Alerts channel
    const AndroidNotificationChannel floodChannel = AndroidNotificationChannel(
      'flood_alerts',
      'Flood Alerts',
      description: 'Critical flood monitoring alerts',
      importance: Importance.high,
      enableVibration: true,
      playSound: true,
    );

    // Create Maintenance channel
    const AndroidNotificationChannel maintenanceChannel = AndroidNotificationChannel(
      'maintenance_alerts',
      'Maintenance Alerts',
      description: 'Regular maintenance reminders',
      importance: Importance.defaultImportance,
      enableVibration: true,
    );

    final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
        FlutterLocalNotificationsPlugin();
    
    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(floodChannel);
    
    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(maintenanceChannel);
  }
  
  static Future<void> _requestPermissions() async {
    // Request notification permission
    await Permission.notification.request();
    
    // For Android 13+ (API level 33+)
    if (await Permission.notification.isDenied) {
      await Permission.notification.request();
    }

  // Request permissions for iOS
    await _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );

    // For Android, we use the permission_handler package instead
    if (GetPlatform.isAndroid) {
      // Check and request exact alarm permission for Android 13+
      if (await Permission.systemAlertWindow.isDenied) {
        await Permission.systemAlertWindow.request();
      }
      
      // Check and request POST_NOTIFICATIONS permission for Android 13+
      if (await Permission.notification.isDenied) {
        await Permission.notification.request();
      }
    }
  }
  
  // Show flood alert notification
  static Future<void> showFloodAlert({
    required String status,
    required double distance,
    required String message,
    required String action,
  }) async {
    final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'flood_alerts',
      'Flood Alerts',
      channelDescription: 'Critical flood monitoring alerts',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
      enableVibration: true,
      playSound: true,
    );
    
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    
    final notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );
    
    await _notificationsPlugin.show(
      0,
      '🚨 PERINGATAN BANJIR - $status',
      '$message\n\n📏 Jarak: ${distance.toStringAsFixed(1)} cm\n⚡ Tindakan: $action',
      notificationDetails,
    );
  }

  static Future<void> showMaintenanceAlert() async {
    final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'maintenance_alerts',
      'Maintenance Alerts',
      channelDescription: 'Regular maintenance reminders',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      showWhen: true,
      enableVibration: true,
    );
    
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    
    final notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );
    
    await _notificationsPlugin.show(
      1,
      '🔧 Waktu Maintenance Sistem',
      'Sistem memerlukan pemeliharaan rutin. Tap untuk melihat checklist maintenance.',
      notificationDetails,
      payload: 'maintenance',
    );
  }
}