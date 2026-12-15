import '../entities/chat_message.dart';
import '../entities/chat_thread.dart';

abstract interface class ChatRepository {
  Future<List<ChatThread>> threads();
  Future<List<ChatMessage>> messages(String threadId);
  Future<ChatMessage> send(String threadId, String body);
  Future<String> openThread(String otherUserId, {String? rideRequestId});
  Future<void> markRead(String threadId);
}
