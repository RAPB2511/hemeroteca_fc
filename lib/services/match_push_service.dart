import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'favorites_services.dart';
import 'notifications.dart';

enum MatchPushEventType { kickoff, goal, fullTime }

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
    debugPrint(
      'FCM background message: ${message.messageId} data=${message.data}',
    );
  } catch (e) {
    debugPrint('Error en background handler FCM: $e');
  }
}

class MatchPushService {
  MatchPushService._();
  static final MatchPushService instance = MatchPushService._();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  bool _initialized = false;

  Future<void> init({
    void Function(MatchPushEventType event, Map<String, dynamic> data)?
    onEventReceived,
    void Function(Map<String, dynamic> data)? onMessageOpened,
  }) async {
    if (_initialized) return;

    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      await _messaging.requestPermission(alert: true, badge: true, sound: true);

      final token = await _messaging.getToken();
      debugPrint('FCM Token: $token');

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final eventType = _parseEventType(message.data['event'] as String?);
        final title =
            message.notification?.title ??
            (message.data['title'] as String?) ??
            'Hemeroteca FC';
        final body =
            message.notification?.body ??
            (message.data['body'] as String?) ??
            '';

        if (title.isNotEmpty || body.isNotEmpty) {
          NotificationService.instance.showMatchAlert(title: title, body: body);
        }

        if (eventType != null && onEventReceived != null) {
          onEventReceived(eventType, message.data);
        }
      });

      final initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null && onMessageOpened != null) {
        onMessageOpened(initialMessage.data);
      }

      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        if (onMessageOpened != null) {
          onMessageOpened(message.data);
        }
      });

      _initialized = true;
    } catch (e) {
      debugPrint('Error inicializando MatchPushService: $e');
    }
  }

  String topicForFavorite(FavoriteItem item) {
    final rawKey = (item.slug != null && item.slug!.trim().isNotEmpty)
        ? '${item.type.name}_${item.slug!}'
        : '${item.type.name}_${item.id}';
    return _sanitizeTopic(rawKey);
  }

  Future<void> setFavoriteSubscription({
    required FavoriteItem item,
    required bool subscribe,
  }) async {
    final topic = topicForFavorite(item);
    if (topic.isEmpty) return;

    try {
      if (subscribe) {
        await _messaging.subscribeToTopic(topic);
        debugPrint('Suscrito al topic: $topic');
      } else {
        await _messaging.unsubscribeFromTopic(topic);
        debugPrint('Cancelada suscripción al topic: $topic');
      }
    } catch (e) {
      debugPrint('Error actualizando suscripción push ($topic): $e');
    }
  }

  Future<void> syncFavoritesSubscriptions(List<FavoriteItem> items) async {
    for (final item in items) {
      await setFavoriteSubscription(item: item, subscribe: true);
    }
  }

  MatchPushEventType? _parseEventType(String? raw) {
    switch (raw) {
      case 'kickoff':
      case 'start':
        return MatchPushEventType.kickoff;
      case 'goal':
        return MatchPushEventType.goal;
      case 'full_time':
      case 'fullTime':
      case 'end':
        return MatchPushEventType.fullTime;
      default:
        return null;
    }
  }

  String _sanitizeTopic(String raw) {
    final cleaned = raw.toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9\-_.~%]'),
      '_',
    );
    return cleaned.length > 120 ? cleaned.substring(0, 120) : cleaned;
  }
}
