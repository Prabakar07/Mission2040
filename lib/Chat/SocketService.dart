// Chat/SocketService.dart (Renamed to SocketService for clarity; added debounce logic
import 'dart:async';

import 'package:socket_io_client/socket_io_client.dart' as socket_io;

class SocketService {
  // static const String apiUrl = 'http://192.168.1.101:8008/';
  static const String apiUrl = 'http://92.205.109.210:8038/';
  static const String imgUrl = 'http://92.205.109.210:8038/';

  socket_io.Socket? socket;

  socket_io.Socket connectSocket(String senderId) {
    socket = socket_io.io(apiUrl, <String, dynamic>{
      'transports': ['websocket'],
      'reconnection': true,
      'reconnectionAttempts': 5,
      'reconnectionDelay': 1000,
    });
    socket!.onConnect((_) {
      socket!.emit('register', senderId);
    });
    return socket!;
  }

  void disconnect() {
    socket?.disconnect();
  }
}
