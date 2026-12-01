import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../shared/widgets/app_header_bar.dart';
import '../../../shared/widgets/error_state_view.dart';
import '../../../shared/widgets/initials_avatar.dart';
import '../data/communication_repository.dart';

class NewMessageScreen extends ConsumerWidget {
  const NewMessageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contacts = ref.watch(contactsProvider);

    return Scaffold(
      appBar: const AppHeaderBar(title: 'New Message', subtitle: 'Choose who to message'),
      body: contacts.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: ErrorStateView(
            error: error,
            onRetry: () => ref.invalidate(contactsProvider),
            fallbackMessage: 'Could not load contacts right now.',
          ),
        ),
        data: (list) {
          if (list.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text('No contacts available to message yet.', style: TextStyle(color: kGreyColor)),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: list.length,
            itemBuilder: (context, index) {
              final contact = list[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: ListTile(
                  leading: InitialsAvatar(name: contact.fullName, size: 40),
                  title: Text(contact.fullName, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(contact.roleLabel, style: const TextStyle(color: kGreyColor)),
                  trailing: const Icon(Icons.chevron_right, color: kGreyColor),
                  onTap: () => context.pushReplacement(
                    Routes.conversationThread,
                    extra: {
                      'userId': contact.userId,
                      'name': contact.fullName,
                      'roleLabel': contact.roleLabel,
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
