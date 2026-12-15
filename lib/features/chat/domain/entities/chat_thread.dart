/// One conversation with a driver, as the server lists it.
class ChatThread {
  const ChatThread({
    required this.id,
    required this.otherId,
    required this.otherName,
    required this.otherRole,
    required this.lastMessage,
    required this.unread,
  });

  final String id;
  final String otherId;
  final String otherName;
  final String otherRole;
  final String? lastMessage;
  final int unread;

  factory ChatThread.fromJson(Map<String, dynamic> json) {
    final other = (json['other'] as Map<String, dynamic>?) ?? const {};
    return ChatThread(
      id: json['id'].toString(),
      otherId: (other['id'] ?? '').toString(),
      otherName: (other['full_name'] as String?) ?? '',
      otherRole: (other['role'] as String?) ?? 'driver',
      lastMessage: json['last_message'] as String?,
      unread: switch (json['unread']) {
        num v => v.toInt(),
        String v => int.tryParse(v) ?? 0,
        _ => 0,
      },
    );
  }
}
