import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:b_risk/core/contacts.dart';
import 'package:b_risk/core/widgets/expressive.dart';
import 'package:b_risk/features/alerts/presentation/widgets/alert_card.dart';
import 'package:b_risk/features/auth/domain/entities/app_user.dart';
import 'package:b_risk/features/auth/presentation/providers/auth_providers.dart';
import 'package:b_risk/features/verification/presentation/verification_providers.dart';

/// Admins: residents waiting for their identity to be checked.
class ReviewListScreen extends ConsumerWidget {
  const ReviewListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingVerificationsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Verify residents')),
      body: pending.when(
        loading: () => const LoadingState(),
        error: (e, _) => ErrorState(
          message: "Couldn't load sign-ups.",
          onRetry: () => ref.invalidate(pendingVerificationsProvider),
        ),
        data: (users) => users.isEmpty
            ? Center(
                child: Text(
                  'No one is waiting. New sign-ups show up here.',
                  style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: users.length,
                separatorBuilder: (_, _) => const SizedBox(height: 2),
                itemBuilder: (context, i) {
                  final u = users[i];
                  return Material(
                    color: theme.colorScheme.surfaceContainerHigh,
                    shape: RoundedRectangleBorder(borderRadius: groupedRadius(i, users.length)),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      onTap: () => context.go('/dashboard/residents/${u.uid}'),
                      leading: CircleAvatar(child: Text(u.name.isEmpty ? '?' : u.name[0].toUpperCase())),
                      title: Text(u.name, style: theme.textTheme.titleMedium),
                      subtitle: Text('${u.age ?? '?'} yrs · ${u.barangay ?? 'No barangay'} · ${u.idType ?? 'No ID'}'),
                      trailing: Text(u.submittedAt == null ? '' : AlertCard.timeAgo(u.submittedAt!, DateTime.now())),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

/// Admins: one resident's details next to their ID photo.
class ReviewDetailScreen extends ConsumerStatefulWidget {
  final String uid;

  const ReviewDetailScreen({super.key, required this.uid});

  @override
  ConsumerState<ReviewDetailScreen> createState() => _ReviewDetailScreenState();
}

class _ReviewDetailScreenState extends ConsumerState<ReviewDetailScreen> {
  bool _busy = false;

  Future<void> _decide(AppUser resident, {String? rejectReason}) async {
    final admin = ref.read(currentUserProvider).value;
    if (admin == null) return;
    setState(() => _busy = true);
    final repo = ref.read(verificationRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (rejectReason == null) {
        await repo.approve(uid: resident.uid, reviewerUid: admin.uid);
      } else {
        await repo.reject(uid: resident.uid, reviewerUid: admin.uid, reason: rejectReason);
      }
      messenger.showSnackBar(SnackBar(
        content: Text('${resident.name} ${rejectReason == null ? 'approved' : 'rejected'}.'),
      ));
      if (mounted) context.go('/dashboard/residents');
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text("Couldn't save the decision. Try again.")));
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _askRejectReason(AppUser resident) async {
    final reason = await showDialog<String>(context: context, builder: (_) => const _RejectDialog());
    if (reason != null) await _decide(resident, rejectReason: reason);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final users = ref.watch(pendingVerificationsProvider).value ?? const [];
    final matches = users.where((u) => u.uid == widget.uid);

    if (matches.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('This sign-up has already been reviewed.')),
      );
    }
    final u = matches.first;
    final photos = ref.watch(verificationPhotosProvider(u.uid));

    Widget row(String label, String? value) => ListTile(
          dense: true,
          title: Text(label, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          subtitle: Text(value ?? '—', style: theme.textTheme.bodyLarge),
        );

    return Scaffold(
      appBar: AppBar(
        title: Text(u.name),
        actions: [
          if (u.phone != null)
            IconButton(tooltip: 'Call ${u.phone}', onPressed: () => callNumber(u.phone!), icon: const Icon(Icons.call_rounded)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          photos.when(
            loading: () => const SizedBox(height: 240, child: LoadingState()),
            error: (e, _) => const SizedBox(height: 120, child: Center(child: Text("Couldn't load the photos."))),
            data: (p) => Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _PhotoTile(label: 'ID', bytes: p.id)),
                const SizedBox(width: 12),
                Expanded(child: _PhotoTile(label: 'Selfie with ID', bytes: p.selfie)),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Check the face matches the selfie and the ID matches the details below. Tap a photo to zoom.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Card.filled(
            color: theme.colorScheme.surfaceContainer,
            child: Column(
              children: [
                row('Full name', u.name),
                row('Birthdate', u.birthDate == null ? null : '${AppUser.formatDate(u.birthDate!)} · ${u.age} years old'),
                row('Barangay', u.barangay),
                row('ID', '${u.idType ?? '—'} · ${u.idNumber ?? '—'}'),
                row('Mobile', u.phone),
                row('Email', u.email),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : () => _askRejectReason(u),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  icon: const Icon(Icons.close_rounded),
                  label: const Text('Reject'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _busy ? null : () => _decide(u),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Approve'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One verification photo; tap to view it full screen and zoom.
class _PhotoTile extends StatelessWidget {
  final String label;
  final Uint8List? bytes;

  const _PhotoTile({required this.label, required this.bytes});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final image = bytes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card.filled(
          color: theme.colorScheme.surfaceContainer,
          child: SizedBox(
            height: 220,
            child: image == null
                ? Center(child: Text('No photo', style: theme.textTheme.bodyMedium))
                : InkWell(
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (_) => Dialog.fullscreen(
                        child: Stack(
                          children: [
                            InteractiveViewer(maxScale: 6, child: Center(child: Image.memory(image))),
                            const Positioned(top: 8, right: 8, child: CloseButton()),
                          ],
                        ),
                      ),
                    ),
                    child: Image.memory(image, fit: BoxFit.cover, semanticLabel: label),
                  ),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, textAlign: TextAlign.center, style: theme.textTheme.labelLarge),
      ],
    );
  }
}

/// Asks for the reason a resident will see; pops it, or null on Cancel.
/// Owns its text controller so it's only disposed after the dialog has
/// finished animating away (disposing it earlier crashed on Cancel).
class _RejectDialog extends StatefulWidget {
  const _RejectDialog();

  @override
  State<_RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends State<_RejectDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reject this sign-up?'),
      content: TextField(
        controller: _reason,
        autofocus: true,
        maxLength: 300,
        maxLines: 3,
        decoration: const InputDecoration(
          labelText: 'Reason the resident will see',
          hintText: 'e.g. The name on the ID does not match',
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            final text = _reason.text.trim();
            Navigator.pop(context, text.isEmpty ? 'Details could not be verified' : text);
          },
          child: const Text('Reject'),
        ),
      ],
    );
  }
}
