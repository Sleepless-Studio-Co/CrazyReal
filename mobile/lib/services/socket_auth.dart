import 'package:socket_io_client/socket_io_client.dart' as io;

import '../auth/auth_service.dart';

/// Le token est relu (et rafraîchi s'il expire) à chaque tentative de
/// connexion, reconnexions automatiques comprises.
io.OptionBuilder withFreshAuth(io.OptionBuilder builder) =>
    builder.setAuthFn((callback) {
      AuthService()
          .getFreshAccessToken()
          .then((token) => callback({'token': token ?? ''}));
    });

/// Le serveur coupe le socket quand le token d'accès expire (S13), et
/// socket.io ne se reconnecte pas tout seul après une coupure côté serveur.
void reconnectOnServerDisconnect(io.Socket socket) {
  socket.onDisconnect((reason) {
    if (reason != 'io server disconnect') return;
    Future.delayed(const Duration(seconds: 2), () {
      if (socket.disconnected) socket.connect();
    });
  });
}
