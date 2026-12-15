import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import '../auth/auth_service.dart';
import '../l10n/app_localizations.dart';
import '../main.dart';
import '../utils/challenge_locale.dart';
import '../utils/media_url.dart';
import 'notification_service.dart';
import 'socket_auth.dart';

class GlobalNotificationService {
  GlobalNotificationService._internal();
  static final GlobalNotificationService _instance =
      GlobalNotificationService._internal();
  factory GlobalNotificationService() => _instance;

  final AuthService _authService = AuthService();
  io.Socket? _socket;
  ServerDisconnectReconnector? _reconnector;
  void Function(String? reason)? _onUserBanned;

  void setUserBannedHandler(void Function(String? reason) handler) {
    _onUserBanned = handler;
  }

  Future<void> connect() async {
    if (_socket != null) return;

    final token = await _authService.getAccessToken();
    if (token == null) return;

    // The server reads the user from the token, sent fresh on each
    // handshake, and closes the socket when the token expires.
    _socket = io.io(
      '$apiBaseUrl/notifications',
      authenticatedSocketOptions(_authService)
          .enableReconnection()
          .disableAutoConnect()
          .build(),
    );
    _reconnector =
        ServerDisconnectReconnector(_socket!, _authService, 'notif-socket');

    _socket!.onConnect((_) => debugPrint('[notif-socket] connected'));

    _socket!.on('userBanned', (data) {
      final map = data is Map
          ? Map<String, dynamic>.from(data)
          : const <String, dynamic>{};
      _onUserBanned?.call(map['reason']?.toString());
    });

    _socket!.on('friendRequestReceived', (data) {
      try {
        final map = Map<String, dynamic>.from(data as Map);
        final username = map['requesterUsername'] as String;

        unawaited(NotificationService().showNotification(
          id: 'friend-$username'.hashCode,
          title: "Demande d'ami",
          body: '$username vous a envoyé une demande d\'ami',
          channelId: 'friend_requests',
        ));
      } catch (e) {
        debugPrint('[notif-socket] error parsing friendRequestReceived: $e');
      }
    });

    _socket!.on('challengeCreated', (data) {
      try {
        final map = Map<String, dynamic>.from(data as Map);
        final title = localizedNotificationTitle(map);
        final context = navigatorKey.currentContext;
        var notificationTitle = 'Nouveau défi';
        var body = title;
        if (context != null) {
          final l10n = AppLocalizations.of(context);
          if (l10n != null) {
            notificationTitle = l10n.notificationChallengeCreatedTitle;
            body = l10n.notificationChallengeCreatedBody(title);
          }
        }
        unawaited(NotificationService().showNotification(
          id: _notificationId(map['challengeId'], 100000),
          title: notificationTitle,
          body: body,
          channelId: 'challenges',
        ));
      } catch (e) {
        debugPrint('[notif-socket] error parsing challengeCreated: $e');
      }
    });

    _socket!.on('challengeReminder', (data) {
      try {
        final map = Map<String, dynamic>.from(data as Map);
        final title = localizedNotificationTitle(map);
        final hours =
            int.tryParse(map['hoursRemaining']?.toString() ?? '') ?? 0;
        final context = navigatorKey.currentContext;
        var notificationTitle = 'Défi bientôt terminé';
        var body = '$title : plus que $hours h restantes';
        if (context != null) {
          final l10n = AppLocalizations.of(context);
          if (l10n != null) {
            notificationTitle = l10n.notificationChallengeReminderTitle;
            body = l10n.notificationChallengeReminderBody(hours, title);
          }
        }
        unawaited(NotificationService().showNotification(
          id: _notificationId(
              map['challengeId'], hours == 24 ? 200000 : 300000),
          title: notificationTitle,
          body: body,
          channelId: 'challenges',
        ));
      } catch (e) {
        debugPrint('[notif-socket] error parsing challengeReminder: $e');
      }
    });

    _socket!.connect();
  }

  int _notificationId(dynamic challengeId, int offset) {
    return offset +
        (challengeId is int
            ? challengeId
            : challengeId.hashCode.abs() % 100000);
  }

  void disconnect() {
    _reconnector?.cancel();
    _reconnector = null;
    _socket?.dispose();
    _socket = null;
  }
}
