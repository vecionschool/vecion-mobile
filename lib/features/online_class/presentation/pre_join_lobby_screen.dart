import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/theme.dart';
import '../../../shared/widgets/app_header_bar.dart';
import '../../auth/data/auth_controller.dart';
import '../data/online_class_models.dart';
import '../data/online_class_repository.dart';

/// The actual video call happens in an external Google Meet call — this
/// screen just lets the host attach/reopen the Meet link for a scheduled
/// class period, and everyone else tap through to join it.
class PreJoinLobbyScreen extends ConsumerStatefulWidget {
  final ClassroomSessionInfo session;
  final String title;
  final String className;

  const PreJoinLobbyScreen({
    super.key,
    required this.session,
    required this.title,
    required this.className,
  });

  @override
  ConsumerState<PreJoinLobbyScreen> createState() => _PreJoinLobbyScreenState();
}

class _PreJoinLobbyScreenState extends ConsumerState<PreJoinLobbyScreen> {
  late ClassroomSessionInfo _session = widget.session;
  final _meetingUrlController = TextEditingController();
  bool _submitting = false;
  String? _error;
  Timer? _pollTimer;

  bool get _isHost => ref.read(authControllerProvider).value?.id == _session.hostUserId;

  @override
  void initState() {
    super.initState();
    _meetingUrlController.text = _session.meetingUrl ?? '';
    _syncPolling();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _meetingUrlController.dispose();
    super.dispose();
  }

  /// Without a live socket, a waiting participant needs some way to notice
  /// the teacher started class — poll every few seconds while that's the
  /// case, and stop as soon as it isn't (live, ended, or the host's own screen).
  void _syncPolling() {
    final shouldPoll = !_isHost && !_session.isLive && !_session.isEnded;
    if (shouldPoll && _pollTimer == null) {
      _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) => _refresh());
    } else if (!shouldPoll && _pollTimer != null) {
      _pollTimer?.cancel();
      _pollTimer = null;
    }
  }

  Future<void> _openMeetLink(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  Future<void> _refresh() async {
    try {
      final refreshed = await ref.read(onlineClassRepositoryProvider).getSession(_session.id);
      if (!mounted) return;
      setState(() => _session = refreshed);
      _syncPolling();
    } catch (_) {
      // Best-effort — keep showing the last known state and keep polling.
    }
  }

  Future<void> _startClass() async {
    final url = _meetingUrlController.text.trim();
    if (url.isEmpty) {
      setState(() => _error = 'Paste the Google Meet link for this class.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final updated = await ref.read(onlineClassRepositoryProvider).startSession(
            _session.id,
            meetingUrl: url,
          );
      if (!mounted) return;
      setState(() => _session = updated);
      await _openMeetLink(updated.meetingUrl!);
    } catch (_) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = 'Could not start this class. Please try again.';
        });
      }
      return;
    }
    if (mounted) setState(() => _submitting = false);
  }

  Future<void> _endClass() async {
    setState(() => _submitting = true);
    try {
      await ref.read(onlineClassRepositoryProvider).endSession(_session.id);
      if (mounted) context.pop();
    } catch (_) {
      if (mounted) {
        setState(() {
          _submitting = false;
          _error = 'Could not end this class. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppHeaderBar(title: 'Online Class'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _session.isLive ? Colors.red : kGreyColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    _session.isLive ? 'LIVE' : (_session.isEnded ? 'ENDED' : 'SCHEDULED'),
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 10),
                Text(widget.title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(widget.className, style: const TextStyle(color: Colors.white70, fontSize: 13)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          if (_session.isEnded)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text('This class has ended.', style: TextStyle(color: kGreyColor)),
              ),
            )
          else if (_isHost)
            ..._buildHostContent()
          else
            ..._buildParticipantContent(),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildHostContent() {
    if (_session.isLive) {
      return [
        const Text('Google Meet Link', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(_session.meetingUrl ?? '', style: const TextStyle(fontSize: 13)),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => _openMeetLink(_session.meetingUrl!),
            icon: const Icon(Icons.videocam),
            label: const Text('Open Meet Link'),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: _submitting ? null : _endClass,
            style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red), foregroundColor: Colors.red),
            child: Text(_submitting ? 'Please wait...' : 'End Class'),
          ),
        ),
      ];
    }

    return [
      const Text('Google Meet Link', style: TextStyle(fontWeight: FontWeight.bold)),
      const SizedBox(height: 4),
      const Text(
        'Create a Google Meet call and paste its link here — this is what your students will join.',
        style: TextStyle(color: kGreyColor, fontSize: 12),
      ),
      const SizedBox(height: 8),
      TextField(
        controller: _meetingUrlController,
        keyboardType: TextInputType.url,
        decoration: const InputDecoration(
          hintText: 'https://meet.google.com/xxx-xxxx-xxx',
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 20),
      SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: _submitting ? null : _startClass,
          icon: const Icon(Icons.videocam),
          label: Text(_submitting ? 'Please wait...' : 'Start Class Now'),
        ),
      ),
      const SizedBox(height: 10),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          onPressed: () => context.pop(),
          child: const Text('Cancel'),
        ),
      ),
    ];
  }

  List<Widget> _buildParticipantContent() {
    if (_session.isLive && _session.meetingUrl != null) {
      return [
        const Text(
          'Your teacher has started this class. Tap below to join the call.',
          style: TextStyle(color: kGreyColor),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => _openMeetLink(_session.meetingUrl!),
            icon: const Icon(Icons.videocam),
            label: const Text('Join Class'),
          ),
        ),
      ];
    }

    return [
      const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Column(
            children: [
              SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(height: 12),
              Text(
                "Waiting for the teacher to start this class — you'll see a Join button here automatically.",
                style: TextStyle(color: kGreyColor),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: _refresh,
          icon: const Icon(Icons.refresh),
          label: const Text('Refresh now'),
        ),
      ),
    ];
  }
}
