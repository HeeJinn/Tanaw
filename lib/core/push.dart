import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:b_risk/features/auth/domain/entities/app_user.dart';
import 'package:b_risk/features/auth/presentation/providers/auth_providers.dart';

part 'push.g.dart';

/// Push notification topics. Staff send from the Firebase console
/// (Messaging > New campaign > Notifications) to the topic "alerts" for
/// everyone, or `barangay-<name>` for one barangay (see README).
abstract final class PushTopics {
  static const all = 'alerts';

  /// "Sto. Niño" -> "barangay-sto-nino"
  static String forBarangay(String name) {
    final slug = name
        .toLowerCase()
        .replaceAll('ñ', 'n')
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return 'barangay-$slug';
  }

  static List<String> forUser(AppUser user) => [all, if (user.barangay != null) forBarangay(user.barangay!)];
}

/// Keeps this phone subscribed to alert topics while an approved account is
/// signed in, and unsubscribes it on sign-out or when the barangay changes.
@Riverpod(keepAlive: true)
Future<void> pushSubscription(Ref ref) async {
  final user = ref.watch(currentUserProvider).value;
  if (user == null || !user.isApproved) return;

  final messaging = FirebaseMessaging.instance;
  final topics = PushTopics.forUser(user);
  ref.onDispose(() {
    for (final t in topics) {
      messaging.unsubscribeFromTopic(t);
    }
  });

  await messaging.requestPermission(); // Android 13+ asks once; later calls don't prompt
  for (final t in topics) {
    await messaging.subscribeToTopic(t);
  }
}
