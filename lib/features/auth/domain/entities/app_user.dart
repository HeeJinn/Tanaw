import 'package:cloud_firestore/cloud_firestore.dart';

/// A signed-in person's profile from `users/{uid}`.
///
/// Residents submit their identity (birthdate, barangay, government ID) and an
/// admin approves or rejects it. Admins are made by setting `role: "admin"` on
/// the doc in the Firebase console.
class AppUser {
  final String uid;
  final String name;
  final String email;
  final String? phone;
  final String? role;
  final DateTime? birthDate;
  final String? barangay;
  final String? idType;
  final String? idNumber;

  /// null = identity not submitted yet; then 'pending', 'approved' or 'rejected'.
  final String? status;

  /// The admin's reason when rejected.
  final String? statusNote;
  final DateTime? submittedAt;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    this.phone,
    this.role,
    this.birthDate,
    this.barangay,
    this.idType,
    this.idNumber,
    this.status,
    this.statusNote,
    this.submittedAt,
  });

  bool get isAdmin => role == 'admin';
  bool get isApproved => isAdmin || status == 'approved';
  int? get age => birthDate == null ? null : ageOn(birthDate!, DateTime.now());

  /// Whole years from [birthDate] to [today].
  static int ageOn(DateTime birthDate, DateTime today) {
    final hadBirthday = today.month > birthDate.month ||
        (today.month == birthDate.month && today.day >= birthDate.day);
    return today.year - birthDate.year - (hadBirthday ? 0 : 1);
  }

  /// Stored as 'YYYY-MM-DD' so the date never shifts with time zones.
  static String formatDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      uid: json['uid'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      phone: json['phone'] as String?,
      role: json['role'] as String?,
      birthDate: DateTime.tryParse(json['birthDate'] as String? ?? ''),
      barangay: json['barangay'] as String?,
      idType: json['idType'] as String?,
      idNumber: json['idNumber'] as String?,
      status: json['status'] as String?,
      statusNote: json['statusNote'] as String?,
      submittedAt: (json['submittedAt'] as Timestamp?)?.toDate(),
    );
  }
}
