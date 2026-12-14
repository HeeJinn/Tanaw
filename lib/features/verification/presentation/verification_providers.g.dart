// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'verification_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(verificationRepository)
final verificationRepositoryProvider = VerificationRepositoryProvider._();

final class VerificationRepositoryProvider
    extends
        $FunctionalProvider<
          VerificationRepository,
          VerificationRepository,
          VerificationRepository
        >
    with $Provider<VerificationRepository> {
  VerificationRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'verificationRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$verificationRepositoryHash();

  @$internal
  @override
  $ProviderElement<VerificationRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  VerificationRepository create(Ref ref) {
    return verificationRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VerificationRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VerificationRepository>(value),
    );
  }
}

String _$verificationRepositoryHash() =>
    r'd2a48b708860938dde0302c6fa22e92c9e2eaefc';

/// Residents waiting for an admin's review.

@ProviderFor(pendingVerifications)
final pendingVerificationsProvider = PendingVerificationsProvider._();

/// Residents waiting for an admin's review.

final class PendingVerificationsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<AppUser>>,
          List<AppUser>,
          Stream<List<AppUser>>
        >
    with $FutureModifier<List<AppUser>>, $StreamProvider<List<AppUser>> {
  /// Residents waiting for an admin's review.
  PendingVerificationsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pendingVerificationsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pendingVerificationsHash();

  @$internal
  @override
  $StreamProviderElement<List<AppUser>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<AppUser>> create(Ref ref) {
    return pendingVerifications(ref);
  }
}

String _$pendingVerificationsHash() =>
    r'c44553d7a3c25743dbadaed0b4aee840b059c879';

@ProviderFor(verificationPhotos)
final verificationPhotosProvider = VerificationPhotosFamily._();

final class VerificationPhotosProvider
    extends
        $FunctionalProvider<
          AsyncValue<({Uint8List? id, Uint8List? selfie})>,
          ({Uint8List? id, Uint8List? selfie}),
          FutureOr<({Uint8List? id, Uint8List? selfie})>
        >
    with
        $FutureModifier<({Uint8List? id, Uint8List? selfie})>,
        $FutureProvider<({Uint8List? id, Uint8List? selfie})> {
  VerificationPhotosProvider._({
    required VerificationPhotosFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'verificationPhotosProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$verificationPhotosHash();

  @override
  String toString() {
    return r'verificationPhotosProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<({Uint8List? id, Uint8List? selfie})> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<({Uint8List? id, Uint8List? selfie})> create(Ref ref) {
    final argument = this.argument as String;
    return verificationPhotos(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is VerificationPhotosProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$verificationPhotosHash() =>
    r'2800837f447b3dd97bca3eda286046627a963ee1';

final class VerificationPhotosFamily extends $Family
    with
        $FunctionalFamilyOverride<
          FutureOr<({Uint8List? id, Uint8List? selfie})>,
          String
        > {
  VerificationPhotosFamily._()
    : super(
        retry: null,
        name: r'verificationPhotosProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  VerificationPhotosProvider call(String uid) =>
      VerificationPhotosProvider._(argument: uid, from: this);

  @override
  String toString() => r'verificationPhotosProvider';
}

/// Opens the camera (front camera for a selfie) or gallery and returns a JPEG
/// small enough that ID photo and selfie fit in one Firestore doc. Tests swap this out.

@ProviderFor(idPhotoPicker)
final idPhotoPickerProvider = IdPhotoPickerProvider._();

/// Opens the camera (front camera for a selfie) or gallery and returns a JPEG
/// small enough that ID photo and selfie fit in one Firestore doc. Tests swap this out.

final class IdPhotoPickerProvider
    extends $FunctionalProvider<PhotoPicker, PhotoPicker, PhotoPicker>
    with $Provider<PhotoPicker> {
  /// Opens the camera (front camera for a selfie) or gallery and returns a JPEG
  /// small enough that ID photo and selfie fit in one Firestore doc. Tests swap this out.
  IdPhotoPickerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'idPhotoPickerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$idPhotoPickerHash();

  @$internal
  @override
  $ProviderElement<PhotoPicker> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PhotoPicker create(Ref ref) {
    return idPhotoPicker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PhotoPicker value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PhotoPicker>(value),
    );
  }
}

String _$idPhotoPickerHash() => r'701b2e39c78a25318b100ac6d99da22bf145a90a';
