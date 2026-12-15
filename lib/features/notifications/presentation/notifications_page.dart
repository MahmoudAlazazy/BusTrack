import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/localization/app_localizations.dart';
import '../../home/presentation/home_page.dart';
import '../domain/entities/app_notification.dart';
import 'notifications_controller.dart';

const _orange = Color(0xFFFF6500);

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key, this.controller});

  /// Injected by the render harness; the app builds its own.
  final NotificationsController? controller;

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  late final NotificationsController _controller =
      widget.controller ?? AppDependencies.createNotificationsController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onControllerChanged);
    _controller.load();
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    // A controller handed in by a harness is the harness's to dispose.
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final List<AppNotification> notifications = _controller.items;
    final hasNotifications = notifications.isNotEmpty;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 12, 10, 0),
          child: Column(
            children: [
              Row(
                children: [
                  const Spacer(),
                  Text(
                    context.l10n.get('notifications'),
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: MaterialLocalizations.of(context)
                        .backButtonTooltip,
                    onPressed: () => Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const HomePage()),
                      (route) => false,
                    ),
                    icon: const Icon(Icons.arrow_back_ios_new),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (_controller.isLoading)
                const Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: Center(child: CircularProgressIndicator()),
                ),
              // The cards are the same cards; the list scrolls, so an account
              // with twenty notifications can still reach the last one.
              if (hasNotifications)
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      for (final notification in notifications)
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _controller.markRead(notification),
                          child: _NotificationCard(
                            title: notification.title,
                            subtitle: notification.message,
                            time: notification.unread ? 'جديد' : '',
                            color: notification.unread ? _orange : Colors.green,
                          ),
                        ),
                    ],
                  ),
                ),
              if (!hasNotifications)
                const Expanded(child: _EmptyNotifications()),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyNotifications extends StatelessWidget {
  const _EmptyNotifications();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Image.asset(
        'assets/no notification yet.png',
        width: 250,
        fit: BoxFit.contain,
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.title,
    required this.subtitle,
    required this.time,
    required this.color,
  });

  final String title;
  final String subtitle;
  final String time;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: isDark ? .35 : .45),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  time,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          DecoratedBox(
            decoration: BoxDecoration(
              color: _orange.withValues(alpha: isDark ? .9 : 1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: const SizedBox(width: 4, height: 42),
          ),
        ],
      ),
    );
  }
}
