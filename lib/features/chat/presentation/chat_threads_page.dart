import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/network/api_client.dart';
import '../domain/entities/chat_thread.dart';
import '../domain/repositories/chat_repository.dart';
import 'chat_conversation_page.dart';

/// The passenger's conversations, newest first, read from the server.
class ChatThreadsPage extends StatefulWidget {
  const ChatThreadsPage({super.key, this.repository});

  /// Injected by the render harness; the app leaves it null.
  final ChatRepository? repository;

  @override
  State<ChatThreadsPage> createState() => _ChatThreadsPageState();
}

class _ChatThreadsPageState extends State<ChatThreadsPage> {
  late final _repository = widget.repository ?? AppDependencies.chatRepository;
  List<ChatThread> _threads = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final threads = await _repository.threads();
      if (!mounted) return;
      setState(() => _threads = threads);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.get('messagesTitle')),
        actions: [
          IconButton(
            tooltip: context.l10n.get('retry'),
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: scheme.error),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(onPressed: _load, child: Text(context.l10n.get('retry'))),
                  ],
                ),
              ),
            )
          : _threads.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  context.l10n.get('noChatThreads'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.separated(
                itemCount: _threads.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final thread = _threads[index];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: scheme.primary.withValues(alpha: .12),
                      child: Text(
                        thread.otherName.isEmpty ? '?' : thread.otherName.characters.first,
                        style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w800),
                      ),
                    ),
                    title: Text(
                      thread.otherName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      thread.lastMessage ?? context.l10n.get('noMessagesYet'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: thread.unread > 0
                        ? Badge(label: Text('${thread.unread}'))
                        : null,
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => ChatConversationPage(
                            threadId: thread.id,
                            title: thread.otherName,
                          ),
                        ),
                      );
                      if (mounted) _load();
                    },
                  );
                },
              ),
            ),
    );
  }
}
