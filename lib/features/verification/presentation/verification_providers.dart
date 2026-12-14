import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:b_risk/features/auth/domain/entities/app_user.dart';
import 'package:b_risk/features/auth/presentation/providers/auth_providers.dart';
import 'package:b_risk/features/verification/data/verification_repository_impl.dart';
import 'package:b_risk/features/verification/domain/verification_repository.dart';

part 'verification_providers.g.dart';

@riverpod
VerificationRepository verificationRepository(Ref ref) {
  return VerificationRepositoryImpl(firestore: FirebaseFirestore.instance);
}

/// Residents waiting for an admin's review.
@riverpod
Stream<List<AppUser>> pendingVerifications(Ref ref) {
  if (!ref.watch(isAdminProvider)) return const Stream.empty();
  return ref.watch(verificationRepositoryProvider).watchPending();
}

@riverpod
Future<({Uint8List? id, Uint8List? selfie})> verificationPhotos(Ref ref, String uid) {
  return ref.watch(verificationRepositoryProvider).getPhotos(uid);
}

typedef PhotoPicker = Future<Uint8List?> Function(ImageSource source, {bool selfie});

/// Opens the camera (front camera for a selfie) or gallery and returns a JPEG
/// small enough that ID photo and selfie fit in one Firestore doc. Tests swap this out.
@riverpod
PhotoPicker idPhotoPicker(Ref ref) {
  return (source, {selfie = false}) async {
    final file = await ImagePicker().pickImage(
      source: source,
      preferredCameraDevice: selfie ? CameraDevice.front : CameraDevice.rear,
      maxWidth: selfie ? 1080 : 1400,
      maxHeight: selfie ? 1080 : 1400,
      imageQuality: 65,
    );
    return file?.readAsBytes();
  };
}
