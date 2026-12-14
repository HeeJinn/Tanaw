// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'push.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Keeps this phone subscribed to alert topics while an approved account is
/// signed in, and unsubscribes it on sign-out or when the barangay changes.

@ProviderFor(pushSubscription)
final pushSubscriptionProvider = PushSubscriptionProvider._();

/// Keeps this phone subscribed to alert topics while an approved account is
/// signed in, and unsubscribes it on sign-out or when the barangay changes.

final class PushSubscriptionProvider
    extends $FunctionalProvider<AsyncValue<void>, void, FutureOr<void>>
    with $FutureModifier<void>, $FutureProvider<void> {
  /// Keeps this phone subscribed to alert topics while an approved account is
  /// signed in, and unsubscribes it on sign-out or when the barangay changes.
  PushSubscriptionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pushSubscriptionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pushSubscriptionHash();

  @$internal
  @override
  $FutureProviderElement<void> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<void> create(Ref ref) {
    return pushSubscription(ref);
  }
}

String _$pushSubscriptionHash() => r'80a0b6bd4d101e585d0c728e03d2dbbbb59721ae';
