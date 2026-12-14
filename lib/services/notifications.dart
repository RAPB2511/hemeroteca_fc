import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();
  static NotificationService get instance => _instance;

  final FlutterLocalNotificationsPlugin plugin =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel matchAlertsChannel =
      AndroidNotificationChannel(
        'hemeroteca_match_alerts',
        'Alertas de partidos favoritos',
        description: 'Inicio, goles y final de partido de favoritos',
        importance: Importance.max,
      );

  Future<void> init() async {
    const initializationSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );

    await plugin.initialize(initializationSettings);

    final android = plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      await android.createNotificationChannel(matchAlertsChannel);
    }
  }

  Future<void> scheduleTimer(int seconds, String title) async {
    const notificationDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        'cooking_timer',
        'Temporitzador de cuina',
        importance: Importance.max,
        priority: Priority.high,
      ),
    );

    await plugin.zonedSchedule(
      0,
      title,
      null,
      tz.TZDateTime.now(tz.UTC).add(Duration(seconds: seconds)),
      notificationDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> showMatchAlert({
    required String title,
    required String body,
  }) async {
    final notificationDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        matchAlertsChannel.id,
        matchAlertsChannel.name,
        channelDescription: matchAlertsChannel.description,
        importance: Importance.max,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    final id = DateTime.now().millisecondsSinceEpoch.remainder(100000);
    await plugin.show(id, title, body, notificationDetails);
  }

  Future<void> requestPermissions() async {
    final android = plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      await android.requestNotificationsPermission();
    }

    final ios = plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (ios != null) {
      await ios.requestPermissions(alert: true, sound: true);
    }
  }

  Future<void> cancelTimer() async {
    await plugin.cancel(0);
  }
}
