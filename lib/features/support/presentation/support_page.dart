import 'package:flutter/material.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/localization/app_localizations.dart';
import '../data/support_api.dart';

class SupportPage extends StatefulWidget {
  const SupportPage({super.key, this.api});

  /// Injected by the render harness; the app leaves it null.
  final SupportApi? api;

  @override
  State<SupportPage> createState() => _SupportPageState();
}

class _SupportPageState extends State<SupportPage> {
  final _messageController = TextEditingController();
  final List<SupportMessage> _messages = [];
  late final SupportApi _api = widget.api ?? AppDependencies.supportApi;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// The conversation lives on the server, so the operator can answer it and
  /// the answer survives a reinstall.
  Future<void> _load() async {
    try {
      final messages = await _api.messages();
      if (!mounted) return;
      setState(() {
        _messages
          ..clear()
          ..addAll(messages);
      });
      await _api.markRead();
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }

  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();
    if (message.isEmpty || _sending) return;
    setState(() => _sending = true);
    _messageController.clear();
    FocusScope.of(context).unfocus();
    try {
      final sent = await _api.send(message);
      if (!mounted) return;
      setState(() => _messages.add(sent));
    } on Exception catch (error) {
      if (!mounted) return;
      // The text goes back into the field so nothing is lost.
      _messageController.text = message;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _openEmojiPicker() {
    FocusScope.of(context).unfocus();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SafeArea(
        child: SizedBox(
          height: 320,
          child: EmojiPicker(
            textEditingController: _messageController,
            config: const Config(
              height: 320,
              checkPlatformCompatibility: false,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? Colors.black
            : Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text(context.l10n.get('technicalSupport')),
          centerTitle: true,
          backgroundColor: Colors.transparent,
          elevation: 0,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(2),
            child: SizedBox(
              height: 2,
              width: double.infinity,
              child: CustomPaint(
                painter: _DashedDividerPainter(
                  color: Theme.of(context).colorScheme.onSurfaceVariant
                      .withValues(alpha: .65),
                ),
              ),
            ),
          ),
        ),
        body: Column(
          children: [
            if (_messages.isEmpty)
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Image.asset(
                        'assets/support_agent2_transparent.png',
                        width: double.infinity,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      context.l10n.get('noSupportChats'),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      context.l10n.get('supportPrompt'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(24, 80, 24, 16),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final message = _messages[index];
                  // His bubble for what the user wrote; the operator's reply
                  // keeps the same shape on the other side so the thread reads
                  // as a conversation.
                  final mine = message.mine;
                  return Align(
                    alignment: mine
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: mine ? scheme.primaryContainer : scheme.surface,
                        borderRadius: BorderRadius.circular(18),
                        // The operator's reply keeps the same shape on the
                        // other side, with a hairline so it reads as an answer
                        // rather than as one of his own messages.
                        border: mine
                            ? null
                            : Border.all(color: scheme.outlineVariant),
                      ),
                      child: Text(
                        message.body,
                        textAlign: TextAlign.right,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          color: mine
                              ? scheme.onPrimaryContainer
                              : scheme.onSurface,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(4, 9, 5, 12),
              decoration: BoxDecoration(
                color: scheme.surface,
                border: Border(top: BorderSide(color: scheme.outlineVariant)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      minLines: 1,
                      maxLines: 4,
                      textAlign: TextAlign.right,
                      textDirection: TextDirection.rtl,
                      textAlignVertical: TextAlignVertical.bottom,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: InputDecoration(
                        hintText: context.l10n.get('writeMessage'),
                        hintStyle: TextStyle(color: scheme.onSurfaceVariant),
                        filled: true,
                        fillColor: scheme.surfaceContainerHighest,
                        suffixIcon: IconButton(
                          onPressed: _openEmojiPicker,
                          icon: Icon(
                            Icons.sentiment_satisfied_alt_outlined,
                            color: scheme.onSurfaceVariant,
                            size: 24,
                          ),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide(color: scheme.outlineVariant),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide(color: scheme.outlineVariant),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: scheme.primary,
                    child: IconButton(
                      onPressed: _sending ? null : _sendMessage,
                      tooltip: context.l10n.get('sendMessage'),
                      icon: const Icon(
                        Icons.send_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedDividerPainter extends CustomPainter {
  const _DashedDividerPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2;
    const dash = 9.0;
    const gap = 5.0;
    for (double x = 0; x < size.width; x += dash + gap) {
      canvas.drawLine(Offset(x, 0), Offset(x + dash, 0), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DashedDividerPainter oldDelegate) =>
      oldDelegate.color != color;
}
