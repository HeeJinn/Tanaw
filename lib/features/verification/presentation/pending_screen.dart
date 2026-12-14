import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_new_shapes/material_new_shapes.dart';
import 'package:b_risk/core/widgets/brand.dart';
import 'package:b_risk/core/widgets/expressive.dart';
import 'package:b_risk/features/auth/domain/entities/app_user.dart';
import 'package:b_risk/features/auth/presentation/providers/auth_providers.dart';
import 'package:b_risk/features/map/presentation/providers/map_providers.dart';
import 'package:b_risk/features/verification/domain/verification_repository.dart';
import 'package:b_risk/features/verification/presentation/privacy.dart';
import 'package:b_risk/features/verification/presentation/verification_providers.dart';

/// Where verified-email accounts wait until an admin approves their identity.
/// Shows the ID form until it's submitted, and again after a rejection.
class PendingScreen extends ConsumerWidget {
  const PendingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            LogoBadge(size: 34),
            SizedBox(width: 10),
            TanawWordmark(fontSize: 22),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
            child: const Text('Sign out'),
          ),
        ],
      ),
      body: user == null
          ? const LoadingState()
          : user.status == 'pending'
          ? _UnderReview(user: user)
          : IdentityForm(user: user),
    );
  }
}

class _UnderReview extends StatelessWidget {
  final AppUser user;

  const _UnderReview({required this.user});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            ShapeIcon(
              icon: Icons.hourglass_top_rounded,
              shape: MaterialShapes.cookie9Sided,
              color: theme.colorScheme.primary,
              size: 96,
            ),
            const SizedBox(height: 24),
            Text(
              'We\'re checking your ID',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium,
            ),
            const SizedBox(height: 12),
            Text(
              'Thanks, ${user.name.split(' ').first}. An MDRRMO Binalonan admin will compare your details '
              'with your ${user.idType ?? 'ID'}. This page opens the app by itself once you\'re approved.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The identity form, prefilled from the profile.
class IdentityForm extends ConsumerStatefulWidget {
  final AppUser user;

  const IdentityForm({super.key, required this.user});

  @override
  ConsumerState<IdentityForm> createState() => _IdentityFormState();
}

class _IdentityFormState extends ConsumerState<IdentityForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.user.name);
  late final _phone = TextEditingController(text: widget.user.phone);
  late final _idNumber = TextEditingController(text: widget.user.idNumber);
  late DateTime? _birthDate = widget.user.birthDate;
  late String? _barangay = widget.user.barangay;
  // A stored type the dropdown doesn't offer would make it throw, so start blank then
  late String? _idType = IdentitySubmission.idTypes.contains(widget.user.idType) ? widget.user.idType : null;
  Uint8List? _photo;
  Uint8List? _selfie;
  bool _consent = false;
  bool _busy = false;
  String? _photoError;
  String? _selfieError;

  @override
  void dispose() {
    for (final c in [_name, _phone, _idNumber]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 25),
      firstDate: DateTime(now.year - 120),
      lastDate: now,
      helpText: 'Birthdate (as on your ID)',
    );
    if (picked != null) setState(() => _birthDate = picked);
  }

  Future<void> _pickPhoto(ImageSource source, {bool selfie = false}) async {
    final bytes = await ref.read(idPhotoPickerProvider)(source, selfie: selfie);
    if (bytes == null) return;
    final tooBig = bytes.length > IdentitySubmission.maxPhotoBytes;
    const tooBigMessage = 'That photo is too large. Please take it again.';
    setState(() {
      if (selfie) {
        _selfie = tooBig ? null : bytes;
        _selfieError = tooBig ? tooBigMessage : null;
      } else {
        _photo = tooBig ? null : bytes;
        _photoError = tooBig ? tooBigMessage : null;
      }
    });
  }

  Widget _photoSection({
    required String title,
    required String hint,
    required Uint8List? bytes,
    required String? error,
    required List<Widget> buttons,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 20),
        Text(title, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(hint, style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
        const SizedBox(height: 12),
        if (bytes != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.memory(
              bytes,
              height: 200,
              fit: BoxFit.cover,
              semanticLabel: title,
              errorBuilder: (_, _, _) => const SizedBox(
                height: 80,
                child: Center(child: Text("Can't preview this photo. Try taking it again.")),
              ),
            ),
          ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(error, style: theme.textTheme.bodySmall?.copyWith(color: scheme.error)),
          ),
        const SizedBox(height: 8),
        Row(children: buttons),
      ],
    );
  }

  Future<void> _submit() async {
    final formOk = _formKey.currentState!.validate();
    setState(() {
      _photoError = _photo == null ? 'Add a photo of your ID' : _photoError;
      _selfieError = _selfie == null ? 'Add a selfie holding your ID' : _selfieError;
    });
    if (!formOk || _photo == null || _selfie == null || _birthDate == null) return;

    setState(() => _busy = true);
    try {
      await ref
          .read(verificationRepositoryProvider)
          .submit(
            widget.user,
            IdentitySubmission(
              name: _name.text.trim(),
              phone: _phone.text.trim(),
              birthDate: _birthDate!,
              barangay: _barangay!,
              idType: _idType!,
              idNumber: _idNumber.text.trim(),
              idPhoto: _photo!,
              selfie: _selfie!,
            ),
          );
      // The profile stream flips to 'pending' and the screen switches by itself
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "Couldn't submit. Check your connection and try again.",
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final barangays = ref.watch(barangaysProvider).value ?? const [];
    final rejected = widget.user.status == 'rejected';

    // Not a ListView: lazily built fields scrolled out of view would skip validation
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Verify your identity', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(
              'To keep Tanaw for real Binalonan residents, an MDRRMO admin checks every account. '
              'Enter your details exactly as they appear on your ID.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (rejected) ...[
              const SizedBox(height: 16),
              Card.filled(
                color: scheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        color: scheme.onErrorContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Your last submission was not approved'
                          '${(widget.user.statusNote ?? '').isEmpty ? '.' : ': ${widget.user.statusNote}'}\n'
                          'Please correct it and submit again.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onErrorContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(
                labelText: 'Full name (as on your ID)',
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.words,
              validator: (v) =>
                  (v ?? '').trim().split(RegExp(r'\s+')).length < 2
                  ? 'Enter your first and last name'
                  : null,
            ),
            const SizedBox(height: 12),
            FormField<DateTime>(
              initialValue: _birthDate,
              validator: (_) =>
                  _birthDate == null ? 'Pick your birthdate' : null,
              builder: (field) => InkWell(
                onTap: () async {
                  await _pickBirthDate();
                  field.didChange(_birthDate);
                },
                borderRadius: BorderRadius.circular(4),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Birthdate',
                    border: const OutlineInputBorder(),
                    errorText: field.errorText,
                    suffixIcon: const Icon(Icons.calendar_month_rounded),
                  ),
                  child: Text(
                    _birthDate == null
                        ? 'Tap to choose'
                        : '${AppUser.formatDate(_birthDate!)}  ·  ${AppUser.ageOn(_birthDate!, DateTime.now())} years old',
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              decoration: const InputDecoration(
                labelText: 'Mobile number',
                hintText: '09XX XXX XXXX',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.phone,
              validator: (v) =>
                  RegExp(r'^\+?[0-9 -]{7,15}$').hasMatch((v ?? '').trim())
                  ? null
                  : 'Enter a valid mobile number',
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: barangays.any((b) => b.name == _barangay)
                  ? _barangay
                  : null,
              decoration: const InputDecoration(
                labelText: 'Barangay where you live',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final b in barangays)
                  DropdownMenuItem(value: b.name, child: Text(b.name)),
              ],
              onChanged: (v) => setState(() => _barangay = v),
              validator: (v) => v == null ? 'Pick your barangay' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _idType,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'ID type',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final t in IdentitySubmission.idTypes)
                  DropdownMenuItem(value: t, child: Text(t)),
              ],
              onChanged: (v) => setState(() => _idType = v),
              validator: (v) =>
                  v == null ? 'Pick the ID you will photograph' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _idNumber,
              decoration: const InputDecoration(
                labelText: 'ID number',
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.characters,
              validator: (v) {
                final n = (v ?? '').trim();
                return n.length < 4 || n.length > 40
                    ? 'Enter the number printed on your ID'
                    : null;
              },
            ),
            _photoSection(
              title: 'Photo of your ID',
              hint: 'Front side, all four corners visible, no glare.',
              bytes: _photo,
              error: _photoError,
              buttons: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => _pickPhoto(ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_rounded),
                    label: Text(_photo == null ? 'Take photo' : 'Retake'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickPhoto(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_rounded),
                    label: const Text('Gallery'),
                  ),
                ),
              ],
            ),
            // Camera only: a gallery picture could be of someone else
            _photoSection(
              title: 'Selfie with your ID',
              hint: 'Hold the same ID next to your face. Good light, no hat or sunglasses.',
              bytes: _selfie,
              error: _selfieError,
              buttons: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => _pickPhoto(ImageSource.camera, selfie: true),
                    icon: const Icon(Icons.face_retouching_natural_rounded),
                    label: Text(_selfie == null ? 'Take selfie' : 'Retake selfie'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            FormField<bool>(
              validator: (_) =>
                  _consent ? null : 'You need to agree before submitting',
              builder: (field) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CheckboxListTile(
                    value: _consent,
                    onChanged: (v) {
                      setState(() => _consent = v ?? false);
                      field.didChange(v);
                    },
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                    title: const Text('I agree to the privacy notice'),
                    subtitle: const Text(kPrivacyNotice),
                  ),
                  if (field.errorText != null)
                    Text(
                      field.errorText!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.error,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _busy ? null : _submit,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
              icon: const Icon(Icons.verified_user_rounded),
              label: Text(_busy ? 'Submitting…' : 'Submit for review'),
            ),
          ],
        ),
      ),
    );
  }
}
