import 'package:socket_io_client/socket_io_client.dart' as io;
import '../core/constants/api_constants.dart';

class SocketService {
  io.Socket? _socket;

  bool get isConnected => _socket?.connected ?? false;

  void connect({
    required String apiBaseUrl,
    required String accessToken,
    required void Function(String event, dynamic data) onEvent,
  }) {
    disconnect();
    final origin = ApiConstants.baseServerOrigin(apiBaseUrl);
    _socket = io.io(
      origin,
      io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .setAuth({'token': accessToken})
          .disableAutoConnect()
          .build(),
    );

    const events = [
      'order_created',
      'order_status_updated',
      'order_schedule_updated',
      'payment_verified',
      'payment_rejected',
      'new_notification',
      'new_comment',
      'new_reply',
      'new_like',
    ];

    for (final evt in events) {
      _socket!.on(evt, (data) => onEvent(evt, data));
    }

    _socket!.connect();
  }

  void joinPost(int postId) {
    _socket?.emit('join_post', postId);
  }

  void leavePost(int postId) {
    _socket?.emit('leave_post', postId);
  }

  void disconnect() {
    _socket?.dispose();
    _socket = null;
  }
}
