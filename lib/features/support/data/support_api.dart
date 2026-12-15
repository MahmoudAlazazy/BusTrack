import '../../../core/network/api_client.dart';

/// One message in the conversation with the fleet operator.
class SupportMessage {
  const SupportMessage({
    required this.id,
    required this.body,
    required this.mine,
    required this.sentAt,
  });

  final String id;
  final String body;

  /// True when the user wrote it, false when the operator did.
  final bool mine;
  final DateTime sentAt;

  factory SupportMessage.fromJson(Map<String, dynamic> json) => SupportMessage(
    id: json['id'] as String? ?? '',
    body: json['body'] as String? ?? '',
    mine: json['mine'] == true,
    sentAt: DateTime.tryParse(json['sent_at'] as String? ?? '') ?? DateTime.now(),
  );
}

/// The support conversation, stored on the server so the console can answer it.
class SupportApi {
  SupportApi(this._api);

  final ApiClient _api;

  Future<List<SupportMessage>> messages() async {
    final data = await _api.get('/support');
    final items = (data['messages'] as List<dynamic>? ?? const []);
    return items
        .map((raw) => SupportMessage.fromJson(raw as Map<String, dynamic>))
        .toList();
  }

  Future<SupportMessage> send(String body) async {
    final data = await _api.post('/support/messages', body: {'body': body});
    return SupportMessage.fromJson(data);
  }

  Future<void> markRead() async {
    await _api.post('/support/read');
  }
}
