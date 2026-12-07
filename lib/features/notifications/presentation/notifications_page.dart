import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations.dart';
import '../../home/presentation/home_page.dart';

const _orange = Color(0xFFFF6500);

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final notifications = <Object>[];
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
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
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
                if (hasNotifications) ...[
                  const _NotificationCard(
                    title: 'رحلتك انتهت بنجاح',
                    subtitle: 'شكرًا لاستخدامك تطبيقنا',
                    time: 'منذ ساعة',
                    color: Colors.green,
                  ),
                  const _NotificationCard(
                    title: 'تحديث جديد للتطبيق',
                    subtitle: 'استمتع بمزايا أفضل',
                    time: 'منذ يوم',
                    color: _orange,
                  ),
                  const _NotificationCard(
                    title: 'استرداد قيمة الأجرة',
                    subtitle: 'تمت إضافة قيمة الأجرة إلى محفظتك',
                    time: 'منذ يومين',
                    color: _orange,
                  ),
                ],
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
