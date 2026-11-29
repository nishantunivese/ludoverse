import 'package:socket_io_client/socket_io_client.dart' as io;

class SocketService {
  static final SocketService instance = SocketService._();
  SocketService._();

  io.Socket? _socket;
  bool get isConnected => _socket?.connected ?? false;

  void connect(String serverUrl, {required String userId, required String displayName}) {
    _socket?.disconnect();
    _socket = io.io(
      serverUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .enableAutoConnect()
          .enableReconnection()
          .build(),
    );

    _socket?.onConnect((_) {
      _socket?.emit('authenticate', {'userId': userId, 'displayName': displayName});
    });
  }

  void createRoom({required String userId, required String displayName, String mode = 'with_friends', int maxPlayers = 4}) {
    _socket?.emit('create_room', {
      'userId': userId,
      'displayName': displayName,
      'mode': mode,
      'maxPlayers': maxPlayers,
    });
  }

  void joinRoom({required String roomId, required String userId, required String displayName}) {
    _socket?.emit('join_room', {
      'roomId': roomId,
      'userId': userId,
      'displayName': displayName,
    });
  }

  void findMatch({required String userId, required String displayName}) {
    _socket?.emit('find_match', {'userId': userId, 'displayName': displayName});
  }

  void cancelMatchmaking() {
    _socket?.emit('cancel_matchmaking');
  }

  void reconnectToRoom({required String roomId, required String userId}) {
    _socket?.emit('reconnect_to_room', {'roomId': roomId, 'userId': userId});
  }

  void on(String event, Function(dynamic) handler) {
    _socket?.on(event, handler);
  }

  void disconnect() {
    _socket?.disconnect();
    _socket = null;
  }
}
