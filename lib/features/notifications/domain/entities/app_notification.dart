class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.message,
    this.unread = true,
  });

  /// The server's id, so the row can be marked read.
  final String id;
  final String title;
  final String message;
  final bool unread;

  AppNotification copyWith({bool? unread}) => AppNotification(
    id: id,
    title: title,
    message: message,
    unread: unread ?? this.unread,
  );
}
