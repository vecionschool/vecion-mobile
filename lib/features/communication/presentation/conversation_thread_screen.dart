import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/theme.dart';
import '../../../shared/widgets/app_header_bar.dart';
import '../../../shared/widgets/error_state_view.dart';
import '../data/communication_models.dart';
import '../data/communication_repository.dart';

class ConversationThreadScreen extends ConsumerStatefulWidget {
  final String userId;
  final String name;
  final String roleLabel;

  const ConversationThreadScreen({
    super.key,
    required this.userId,
    required this.name,
    required this.roleLabel,
  });

  @override
  ConsumerState<ConversationThreadScreen> createState() => _ConversationThreadScreenState();
}

class _ConversationThreadScreenState extends ConsumerState<ConversationThreadScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  bool _sending = false;
  bool _markedRead = false;

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _markUnreadAsRead(List<ThreadMessage> messages, String? myUserId) async {
    if (_markedRead || myUserId == null) return;
    _markedRead = true;
    final repo = ref.read(communicationRepositoryProvider);
    for (final m in messages) {
      if (m.recipientId == myUserId && !m.isRead) {
        await repo.markMessageAsRead(m.id);
      }
    }
  }

  Future<void> _send() async {
    final body = _controller.text.trim();
    if (body.isEmpty) return;
    setState(() => _sending = true);
    try {
      await ref.read(communicationRepositoryProvider).sendMessage(widget.userId, body);
      _controller.clear();
      ref.invalidate(threadProvider(widget.userId));
      ref.invalidate(conversationsProvider);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not send this message. Please try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final thread = ref.watch(threadProvider(widget.userId));
    final myUserId = ref.watch(currentUserIdProvider);

    return Scaffold(
      appBar: AppHeaderBar(title: '${widget.name} (${widget.roleLabel})'),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: const Color(0xFFEAF2FB),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 16, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Direct message with ${widget.roleLabel.toLowerCase()}',
                    style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: thread.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: ErrorStateView(
                  error: error,
                  onRetry: () => ref.invalidate(threadProvider(widget.userId)),
                  fallbackMessage: 'Could not load this conversation.',
                ),
              ),
              data: (messages) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _markUnreadAsRead(messages, myUserId);
                });
                if (messages.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Text('No messages yet. Say hello!', style: TextStyle(color: kGreyColor)),
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final m = messages[index];
                    final isMine = m.senderId == myUserId;
                    return _MessageBubble(
                      message: m,
                      isMine: isMine,
                      senderLabel: isMine ? null : widget.name,
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: 'Type message...',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    child: IconButton(
                      onPressed: _sending ? null : _send,
                      icon: const Icon(Icons.send, color: Colors.white, size: 18),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ThreadMessage message;
  final bool isMine;
  final String? senderLabel;

  const _MessageBubble({required this.message, required this.isMine, required this.senderLabel});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (senderLabel != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4, left: 4),
              child: Text(senderLabel!, style: const TextStyle(color: kGreyColor, fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          Container(
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isMine ? Theme.of(context).colorScheme.primary : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(message.body, style: TextStyle(color: isMine ? Colors.white : Colors.black87, fontSize: 14)),
                const SizedBox(height: 4),
                Text(
                  DateFormat('h:mm a').format(message.createdAt),
                  style: TextStyle(color: isMine ? Colors.white70 : kGreyColor, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
