import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app/theme.dart';
import '../../../shared/widgets/app_header_bar.dart';

/// Local, device-side notification preferences — there's no backend concept
/// of per-channel notification settings, so these are stored the same way
/// Student's `_NotificationPrefsTab` already does (SharedPreferences), just
/// as Teacher's own standalone screen (reached via a header icon) rather
/// than a Communication tab, matching Teacher's own Figma frame.
class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

const _kMessagesFromParentsKeys = [
  ('parent_msg_push', 'Push Notification'),
  ('parent_msg_badge', 'In-app Badge'),
  ('parent_msg_email', 'Email'),
];

const _kClassAnnouncementsKeys = [
  ('class_announce_push', 'Push Notification'),
  ('class_announce_badge', 'In-app Badge'),
];

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  final Map<String, bool> _values = {
    for (final k in [..._kMessagesFromParentsKeys, ..._kClassAnnouncementsKeys]) k.$1: true,
  };
  bool _quietHoursEnabled = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      for (final key in _values.keys) {
        _values[key] = prefs.getBool('notif_pref_$key') ?? true;
      }
      _quietHoursEnabled = prefs.getBool('notif_pref_quiet_hours') ?? false;
      _loaded = true;
    });
  }

  Future<void> _toggle(String key, bool value) async {
    setState(() => _values[key] = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notif_pref_$key', value);
  }

  Future<void> _toggleQuietHours(bool value) async {
    setState(() => _quietHoursEnabled = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notif_pref_quiet_hours', value);
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: const AppHeaderBar(title: 'Notification Settings'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _PrefsCard(title: 'Messages from Parents', keys: _kMessagesFromParentsKeys, values: _values, onChanged: _toggle),
          const SizedBox(height: 16),
          _PrefsCard(title: 'Class Announcements', keys: _kClassAnnouncementsKeys, values: _values, onChanged: _toggle),
          const SizedBox(height: 16),
          Text('Quiet Hours', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFF333333))),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE2E8F0))),
            child: SwitchListTile(
              title: const Text('Enable Quiet Hours', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('9:00 PM - 6:00 AM', style: TextStyle(color: kGreyColor, fontSize: 12)),
              value: _quietHoursEnabled,
              onChanged: _toggleQuietHours,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: const Color(0xFFEAF2FB), borderRadius: BorderRadius.circular(12)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: Theme.of(context).colorScheme.primary, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Notifications are sent by your school. Your device notification settings must also allow this app to send alerts.',
                    style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PrefsCard extends StatelessWidget {
  final String title;
  final List<(String, String)> keys;
  final Map<String, bool> values;
  final void Function(String key, bool value) onChanged;
  const _PrefsCard({required this.title, required this.keys, required this.values, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFF333333))),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE2E8F0))),
          child: Column(
            children: [
              for (var i = 0; i < keys.length; i++) ...[
                SwitchListTile(
                  title: Text(keys[i].$2, style: const TextStyle(fontWeight: FontWeight.w600)),
                  value: values[keys[i].$1] ?? true,
                  onChanged: (v) => onChanged(keys[i].$1, v),
                ),
                if (i != keys.length - 1) const Divider(height: 1),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
