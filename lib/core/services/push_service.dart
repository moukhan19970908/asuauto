import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Канал, в котором показываются все пуши приложения.
///
/// Его id обязан совпадать с `default_notification_channel_id` в
/// AndroidManifest.xml: иначе фоновые пуши (их рисует сама система) и
/// foreground-пуши (их рисуем мы) попадут в разные каналы с разными
/// настройками звука и важности.
const AndroidNotificationChannel _channel = AndroidNotificationChannel(
  'asuauto_high_importance',
  'Уведомления ASU Auto',
  description: 'Акции, статус заказов и напоминания о сервисе.',
  importance: Importance.high,
);

/// Обработчик пушей, пришедших когда приложение в фоне или выгружено.
///
/// Запускается в отдельном изоляте, поэтому обязан быть top-level функцией
/// с `@pragma('vm:entry-point')` и сам поднимать Firebase.
@pragma('vm:entry-point')
Future<void> _onBackgroundMessage(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('Пуш в фоне: ${message.messageId}');
}

/// Обёртка над FCM: разрешения, канал уведомлений, токен и реакция на тап.
class PushService {
  PushService._();

  static final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  static void Function(Map<String, dynamic> data)? _onTap;

  static String? _cachedToken;

  /// Вызывать один раз после `Firebase.initializeApp()`.
  ///
  /// [onTap] получает `data` пуша, по которому пользователь открыл приложение —
  /// сюда можно повесить навигацию на нужный экран.
  static Future<void> init({
    void Function(Map<String, dynamic> data)? onTap,
  }) async {
    _onTap = onTap;

    FirebaseMessaging.onBackgroundMessage(_onBackgroundMessage);

    await FirebaseMessaging.instance.requestPermission();

    if (Platform.isAndroid) {
      await _local.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
        onDidReceiveNotificationResponse: (response) {
          final String? payload = response.payload;
          if (payload != null) _onTap?.call(<String, dynamic>{'route': payload});
        },
      );
      await _local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(_channel);
    } else {
      // На iOS баннер в foreground показывает сама система, локальные
      // уведомления для этого не нужны.
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
            alert: true,
            badge: true,
            sound: true,
          );
    }

    FirebaseMessaging.onMessage.listen(_showForeground);
    FirebaseMessaging.onMessageOpenedApp.listen(
      (message) => _onTap?.call(message.data),
    );
    FirebaseMessaging.instance.onTokenRefresh.listen((t) => _cachedToken = t);

    // Прогреваем кэш: к моменту /verifyOtp токен должен быть уже готов,
    // иначе первый запрос успеет уйти без него.
    unawaited(token());

    // Пуш, которым приложение было запущено из выгруженного состояния.
    final RemoteMessage? initial = await FirebaseMessaging.instance
        .getInitialMessage();
    if (initial != null) _onTap?.call(initial.data);
  }

  /// Токен устройства для адресных пушей — уходит в `/verifyOtp` и
  /// `/createUser`, чтобы 1С привязала устройство к клиенту.
  ///
  /// Возвращает null, если пользователь не дал разрешение на уведомления,
  /// на iOS APNs ещё не выдал свой токен или Firebase не поднят (юнит-тесты).
  /// Вход в приложение из-за этого ломаться не должен, поэтому ошибки глушим.
  static Future<String?> token() async {
    if (_cachedToken != null) return _cachedToken;
    try {
      if (Platform.isIOS) {
        // До того как APNs выдаст токен, getToken() вернёт null.
        final String? apns = await FirebaseMessaging.instance.getAPNSToken();
        if (apns == null) return null;
      }
      return _cachedToken = await FirebaseMessaging.instance.getToken();
    } catch (e) {
      debugPrint('Не удалось получить FCM-токен: $e');
      return null;
    }
  }

  /// FCM периодически перевыпускает токен — на это нужно подписаться и
  /// отправлять новый токен на бэкенд.
  static Stream<String> get onTokenRefresh =>
      FirebaseMessaging.instance.onTokenRefresh;

  /// Android сам ничего не показывает, пока приложение открыто, — рисуем сами.
  static Future<void> _showForeground(RemoteMessage message) async {
    final RemoteNotification? notification = message.notification;
    if (notification == null || !Platform.isAndroid) return;

    await _local.show(
      id: notification.hashCode,
      title: notification.title,
      body: notification.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
      payload: message.data['route'] as String?,
    );
  }
}
