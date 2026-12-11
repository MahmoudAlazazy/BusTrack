import 'package:flutter/material.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/settings/app_settings_controller.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AppSettingsController.instance,
      builder: (context, _) {
        final scheme = Theme.of(context).colorScheme;
        return Scaffold(
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? Colors.black
              : Theme.of(context).scaffoldBackgroundColor,
          appBar: AppBar(
            title: Text(
              context.l10n.get('aboutBusTrack'),
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            centerTitle: true,
            backgroundColor: Colors.transparent,
          ),
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                height: MediaQuery.of(context).size.height * .82,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: scheme.outlineVariant,
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: .08),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Icon(
                          Icons.directions_bus_rounded,
                          color: Color(0xFFFF6500),
                          size: 58,
                        ),
                      ),
                      SizedBox(height: 12),
                      Center(
                        child: Text(
                          'تـوصيلة',
                          style: TextStyle(
                            color: Color(0xFFFF6500),
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      SizedBox(height: 5),
                      Center(
                        child: Text(
                          context.l10n.get('smartTravel'),
                          style: TextStyle(
                            color: Color(0xFF9A712A),
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      SizedBox(height: 24),
                      Divider(color: scheme.outlineVariant),
                      SizedBox(height: 20),
                      Text(
                        context.l10n.get('aboutOverview'),
                        style: TextStyle(
                          color: scheme.primary,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        context.l10n.get('aboutDescription'),
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          height: 1.7,
                          fontSize: 14,
                        ),
                      ),
                      SizedBox(height: 22),
                      Text(
                        context.l10n.get('ourVision'),
                        style: TextStyle(
                          color: Color(0xFF9A712A),
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        context.l10n.get('visionDescription'),
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          height: 1.7,
                          fontSize: 14,
                        ),
                      ),
                      SizedBox(height: 22),
                      Text(
                        context.l10n.get('appVersion'),
                        style: TextStyle(
                          color: Color(0xFF9A712A),
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        context.l10n.get('versionDescription'),
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          height: 1.7,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
