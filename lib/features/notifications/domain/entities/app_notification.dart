class AppNotification {
  final String title;
  final String message;
  final bool unread;
  const AppNotification({
    required this.title,
    required this.message,
    this.unread = true,
  });
}
