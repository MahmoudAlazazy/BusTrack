/// One message in a conversation. `mine` comes from the server, which knows
/// who sent it, so the bubble side never depends on a local guess.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.body,
    required this.mine,
    required this.sentAt,
  });

  final String id;
  final String body;
  final bool mine;
  final DateTime? sentAt;

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
    id: json['id'].toString(),
    body: (json['body'] as String?) ?? '',
    mine: json['mine'] == true,
    sentAt: DateTime.tryParse((json['sent_at'] as String?) ?? '')?.toLocal(),
  );
}
