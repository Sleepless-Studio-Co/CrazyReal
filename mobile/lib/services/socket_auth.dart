import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../auth/auth_service.dart';

/// Socket options whose handshake carries a fresh access token.
///
/// The auth callback runs on every (re)connection, automatic reconnects after
/// a network drop included, so the server never sees a stale token.
io.OptionBuilder authenticatedSocketOptions(AuthService authService) {
  return io.OptionBuilder()
      .setTransports(['websocket'])
      .setAuthFn((callback) {
    authService.getAccessToken().then(
          (token) => callback({'token': token ?? ''}),
          onError: (_) => callback({'token': ''}),
        );
  });
}

/// Reconnects a socket that the server closed.
///
/// The server disconnects a socket when its access token expires, or refuses
/// it when the token is invalid. socket.io never reconnects by itself after a
/// server-side disconnect, so this does, with a growing delay while the
/// server keeps refusing. Stops once the user is logged out.
class ServerDisconnectReconnector {
  ServerDisconnectReconnector(this._socket, this._authService, this._tag) {
    _socket.onConnect((_) => _connectedAt = DateTime.now());
    _socket.onDisconnect(_onDisconnect);
  }

  final io.Socket _socket;
  final AuthService _authService;
  final String _tag;

  DateTime? _connectedAt;
  int _failures = 0;
  Timer? _timer;
  bool _cancelled = false;

  void _onDisconnect(dynamic reason) {
    if (_cancelled || reason != 'io server disconnect') return;

    // A connection that held for a while was a normal token expiry; one that
    // drops right away means the server is refusing us.
    final connectedAt = _connectedAt;
    final lasted = connectedAt == null
        ? Duration.zero
        : DateTime.now().difference(connectedAt);
    _failures = lasted > const Duration(seconds: 30) ? 0 : _failures + 1;
    final delay = Duration(seconds: min(60, 1 << min(_failures, 6)));

    debugPrint('[$_tag] closed by the server, reconnecting in ${delay.inSeconds}s');
    _timer?.cancel();
    _timer = Timer(delay, _reconnect);
  }

  Future<void> _reconnect() async {
    if (_cancelled) return;
    final token = await _authService.getAccessToken();
    if (_cancelled || token == null || token.isEmpty) return;
    if (_socket.disconnected) _socket.connect();
  }

  /// Call before disposing the socket.
  void cancel() {
    _cancelled = true;
    _timer?.cancel();
  }
}
