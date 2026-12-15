import '../../../../core/network/api_client.dart';
import '../../domain/entities/chat_message.dart';
import '../../domain/entities/chat_thread.dart';
import '../../domain/repositories/chat_repository.dart';

class ChatApiRepository implements ChatRepository {
  ChatApiRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<ChatThread>> threads() async {
    final data = await _api.get('/threads');
    final items = data['items'] as List<dynamic>? ?? const [];
    return items
        .map((raw) => ChatThread.fromJson(raw as Map<String, dynamic>))
        .toList(growable: false);
  }

  @override
  Future<List<ChatMessage>> messages(String threadId) async {
    final data = await _api.get(
      '/threads/$threadId/messages',
      query: {'limit': '100'},
    );
    final items = data['items'] as List<dynamic>? ?? const [];
    return items
        .map((raw) => ChatMessage.fromJson(raw as Map<String, dynamic>))
        .toList(growable: false);
  }

  @override
  Future<ChatMessage> send(String threadId, String body) async {
    final data = await _api.post(
      '/threads/$threadId/messages',
      body: {'body': body},
    );
    return ChatMessage.fromJson(data);
  }

  @override
  Future<String> openThread(String otherUserId, {String? rideRequestId}) async {
    final data = await _api.post(
      '/threads',
      body: {
        'other_user_id': otherUserId,
        if (rideRequestId != null) 'ride_request_id': rideRequestId,
      },
    );
    return data['id'].toString();
  }

  @override
  Future<void> markRead(String threadId) async {
    await _api.post('/threads/$threadId/read');
  }
}
