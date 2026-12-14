import 'dart:typed_data';
import 'package:b_risk/features/auth/domain/entities/app_user.dart';

/// What a resident submits so an admin can confirm they are real.
class IdentitySubmission {
  final String name;
  final String phone;
  final DateTime birthDate;
  final String barangay;
  final String idType;
  final String idNumber;
  final Uint8List idPhoto; // JPEG

  /// The resident holding the same ID next to their face (JPEG).
  final Uint8List selfie;

  const IdentitySubmission({
    required this.name,
    required this.phone,
    required this.birthDate,
    required this.barangay,
    required this.idType,
    required this.idNumber,
    required this.idPhoto,
    required this.selfie,
  });

  /// Both photos share one Firestore doc, which maxes out at 1 MiB.
  static const maxPhotoBytes = 450 * 1024;

  static const idTypes = [
    'PhilSys National ID',
    "Driver's License",
    'Passport',
    'UMID / SSS ID',
    "Voter's ID",
    'Postal ID',
    'PRC ID',
    'PhilHealth ID',
    'Senior Citizen ID',
    'PWD ID',
    'School ID',
    'Barangay ID',
  ];
}

abstract class VerificationRepository {
  /// Saves the identity on the profile (status becomes 'pending') and the ID
  /// photo and selfie in a private doc, in one write.
  Future<void> submit(AppUser user, IdentitySubmission submission);

  /// Residents waiting for review, oldest first. Admins only.
  Stream<List<AppUser>> watchPending();

  Future<({Uint8List? id, Uint8List? selfie})> getPhotos(String uid);

  /// Both also delete the photos: they're only kept while the review is open.
  Future<void> approve({required String uid, required String reviewerUid});
  Future<void> reject({required String uid, required String reviewerUid, required String reason});
}
