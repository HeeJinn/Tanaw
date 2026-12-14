import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:b_risk/features/auth/domain/entities/app_user.dart';
import 'package:b_risk/features/verification/domain/verification_repository.dart';

class VerificationRepositoryImpl implements VerificationRepository {
  final FirebaseFirestore firestore;

  const VerificationRepositoryImpl({required this.firestore});

  DocumentReference<Map<String, dynamic>> _photo(String uid) => firestore.doc('idPhotos/$uid');

  @override
  Future<void> submit(AppUser user, IdentitySubmission s) async {
    final profile = firestore.doc('users/${user.uid}');
    final identity = {
      'name': s.name,
      'phone': s.phone,
      'birthDate': AppUser.formatDate(s.birthDate),
      'barangay': s.barangay,
      'idType': s.idType,
      'idNumber': s.idNumber,
      'status': 'pending',
      'submittedAt': FieldValue.serverTimestamp(),
    };
    // Accounts made before profiles existed have no users doc yet
    final exists = (await profile.get()).exists;
    final batch = firestore.batch();
    if (exists) {
      batch.update(profile, identity);
    } else {
      batch.set(profile, {
        ...identity,
        'uid': user.uid,
        'email': user.email,
        'createdAt': DateTime.now().millisecondsSinceEpoch,
      });
    }
    batch.set(_photo(user.uid), {
      'image': Blob(s.idPhoto),
      'selfie': Blob(s.selfie),
      'contentType': 'image/jpeg',
      'uploadedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  @override
  Stream<List<AppUser>> watchPending() {
    // Sorted here so the query needs no composite index
    return firestore.collection('users').where('status', isEqualTo: 'pending').snapshots().map((snap) {
      final users = snap.docs.map((d) => AppUser.fromJson(d.data())).toList();
      return users..sort((a, b) => (a.submittedAt ?? DateTime.now()).compareTo(b.submittedAt ?? DateTime.now()));
    });
  }

  @override
  Future<({Uint8List? id, Uint8List? selfie})> getPhotos(String uid) async {
    final data = (await _photo(uid).get()).data();
    return (id: (data?['image'] as Blob?)?.bytes, selfie: (data?['selfie'] as Blob?)?.bytes);
  }

  Future<void> _decide(String uid, Map<String, Object> fields) {
    return (firestore.batch()
          ..update(firestore.doc('users/$uid'), {...fields, 'reviewedAt': FieldValue.serverTimestamp()})
          ..delete(_photo(uid)))
        .commit();
  }

  @override
  Future<void> approve({required String uid, required String reviewerUid}) =>
      _decide(uid, {'status': 'approved', 'statusNote': '', 'reviewedBy': reviewerUid});

  @override
  Future<void> reject({required String uid, required String reviewerUid, required String reason}) =>
      _decide(uid, {'status': 'rejected', 'statusNote': reason, 'reviewedBy': reviewerUid});
}
