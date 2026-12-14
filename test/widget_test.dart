import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';

import 'package:b_risk/core/push.dart';
import 'package:b_risk/core/router/router.dart';
import 'package:b_risk/core/theme/app_theme.dart';
import 'package:b_risk/features/alerts/domain/entities/alert.dart';
import 'package:b_risk/features/alerts/domain/repositories/alert_repository.dart';
import 'package:b_risk/features/alerts/presentation/alerts_screen.dart';
import 'package:b_risk/features/alerts/presentation/providers/alert_providers.dart';
import 'package:b_risk/features/alerts/presentation/widgets/alert_card.dart';
import 'package:b_risk/features/auth/domain/entities/app_user.dart';
import 'package:b_risk/features/auth/domain/repositories/auth_repository.dart';
import 'package:b_risk/features/auth/presentation/providers/auth_providers.dart';
import 'package:b_risk/features/auth/presentation/auth_screen.dart';
import 'package:b_risk/features/auth/presentation/verify_email_screen.dart';
import 'package:b_risk/features/verification/domain/verification_repository.dart';
import 'package:b_risk/features/verification/presentation/pending_screen.dart';
import 'package:b_risk/features/verification/presentation/review_screens.dart';
import 'package:b_risk/features/verification/presentation/verification_providers.dart';
import 'package:b_risk/features/dashboard/presentation/dashboard_screen.dart';
import 'package:b_risk/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:b_risk/features/map/data/models/barangay_model.dart';
import 'package:b_risk/features/map/domain/entities/barangay.dart';
import 'package:b_risk/features/map/domain/repositories/barangay_repository.dart';
import 'package:b_risk/features/map/presentation/providers/map_providers.dart';
import 'package:b_risk/features/map/presentation/widgets/charts/temperature_line_chart.dart';
import 'package:b_risk/features/messages/domain/entities/chat.dart';
import 'package:b_risk/features/messages/domain/repositories/chat_repository.dart';
import 'package:b_risk/features/messages/presentation/messages_screen.dart';
import 'package:b_risk/features/messages/presentation/providers/chat_providers.dart';
import 'package:b_risk/features/reports/domain/entities/report.dart';
import 'package:b_risk/features/reports/domain/repositories/report_repository.dart';
import 'package:b_risk/features/reports/presentation/providers/report_providers.dart';
import 'package:b_risk/features/reports/presentation/reports_screen.dart';

// Same files tool/seed/seed.mjs uploads to Firestore.
List<Map<String, dynamic>> _seed(String name) =>
    (jsonDecode(File('tool/seed/$name.json').readAsStringSync()) as List).cast();

final seedBarangays = _seed('barangays').map(BarangayModel.fromJson).toList();
final seedAlerts = [
  for (final a in _seed('alerts'))
    Alert(
      id: a['id'],
      title: a['title'],
      description: a['description'],
      severity: a['severity'],
      type: a['type'],
      barangayName: a['barangayName'],
      timestamp: DateTime.now().subtract(Duration(minutes: a['minutesAgo'])),
    ),
];

final tinyJpeg = base64Decode(
  '/9j/4AAQSkZJRgABAQEAYABgAAD/2wBDAAMCAgMCAgMDAwMEAwMEBQgFBQQEBQoHBwYIDAoMDAsKCwsNDhIQDQ4RDgsLEBYQERMUFRUVDA8XGBYUGBIUFRT/2wBDAQMEBAUEBQkFBQkUDQsNFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBT/wAARCAADAAQDASIAAhEBAxEB/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUFBAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAECAxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9oADAMBAAIRAxEAPwDEooor9dPyQ//Z',
);

const ana = AppUser(uid: 'ana', name: 'Ana Cruz', email: 'ana@x.ph', phone: '09171234567', status: 'approved');
const newcomer = AppUser(uid: 'nina', name: 'Nina Santos', email: 'nina@x.ph', phone: '09181234567');
final pendingNina = AppUser(
  uid: 'nina',
  name: 'Nina Santos',
  email: 'nina@x.ph',
  phone: '09181234567',
  birthDate: DateTime(2001, 4, 9),
  barangay: 'Bued',
  idType: 'PhilSys National ID',
  idNumber: '1234-5678-9012',
  status: 'pending',
  submittedAt: DateTime.now(),
);
const staff = AppUser(uid: 'staff', name: 'MDRRMO Staff', email: 'staff@x.ph', role: 'admin');

class FakeBarangayRepository implements BarangayRepository {
  @override
  Stream<List<Barangay>> watchBarangays() => Stream.value(seedBarangays);
}

class FakeAlertRepository implements AlertRepository {
  Set<String> saved = {};

  @override
  Stream<List<Alert>> watchAlerts() => Stream.value(seedAlerts);

  @override
  Future<Set<String>> getReadIds() async => saved;

  @override
  Future<void> saveReadIds(Set<String> ids) async => saved = ids;
}

class FakeAuthRepository implements AuthRepository {
  final AppUser user;
  final bool verified;
  int verificationEmails = 0;

  FakeAuthRepository(this.user, {this.verified = true});

  @override
  Stream<AuthSession?> watchSession() =>
      Stream.value((uid: user.uid, email: user.email, emailVerified: verified));

  @override
  Future<void> sendEmailVerification() async => verificationEmails++;

  @override
  Future<bool> refreshEmailVerified() async => verified;

  @override
  Stream<AppUser> watchProfile(String uid) => Stream.value(user);

  @override
  Future<void> signIn({required String email, required String password}) async {}

  @override
  Future<void> register({required String name, required String phone, required String email, required String password}) async {}

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> signOut() async {}
}

class FakeReportRepository implements ReportRepository {
  final submitted = <Map<String, String>>[];
  final mine = Report(
    id: 'r1',
    reporterUid: 'ana',
    reporterName: 'Ana Cruz',
    type: 'flood',
    barangayName: 'Bued',
    details: 'Water rising near the bridge',
    status: 'pending',
    createdAt: DateTime.now(),
  );
  final others = Report(
    id: 'r2',
    reporterUid: 'ben',
    reporterName: 'Ben Reyes',
    type: 'heat',
    barangayName: 'Capas',
    details: 'Very hot at the market',
    status: 'reviewing',
    createdAt: DateTime.now(),
  );

  @override
  Future<void> submit({required AppUser reporter, required String type, required String barangayName, required String details}) async {
    submitted.add({'uid': reporter.uid, 'type': type, 'barangay': barangayName, 'details': details});
  }

  @override
  Stream<List<Report>> watchMine(String uid) => Stream.value([mine]);

  @override
  Stream<List<Report>> watchAll() => Stream.value([mine, others]);

  @override
  Future<void> setStatus(String id, String status) async {}
}

class FakeChatRepository implements ChatRepository {
  final sent = <String>[];

  @override
  Stream<List<ChatMessage>> watchMessages(String threadUid) => Stream.value([
        ChatMessage(id: 'm1', text: 'Is the road to Bued passable?', senderUid: 'ana', fromAdmin: false, createdAt: DateTime.now()),
        ChatMessage(id: 'm2', text: 'Not yet, use the highway.', senderUid: 'staff', fromAdmin: true, createdAt: DateTime.now()),
      ]);

  @override
  Stream<List<ChatThread>> watchThreads() => Stream.value([
        ChatThread(uid: 'ana', userName: 'Ana Cruz', lastMessage: 'Not yet, use the highway.', updatedAt: DateTime.now()),
      ]);

  @override
  Stream<ChatThread?> watchThread(String threadUid) => Stream.value(null);

  @override
  Future<void> send({required String threadUid, required AppUser sender, required String text}) async => sent.add(text);
}

class FakeVerificationRepository implements VerificationRepository {
  final submitted = <IdentitySubmission>[];
  final decisions = <String>[];

  @override
  Future<void> submit(AppUser user, IdentitySubmission submission) async => submitted.add(submission);

  @override
  Stream<List<AppUser>> watchPending() => Stream.value([pendingNina]);

  @override
  Future<({Uint8List? id, Uint8List? selfie})> getPhotos(String uid) async => (id: tinyJpeg, selfie: tinyJpeg);

  @override
  Future<void> approve({required String uid, required String reviewerUid}) async =>
      decisions.add('approve $uid by $reviewerUid');

  @override
  Future<void> reject({required String uid, required String reviewerUid, required String reason}) async =>
      decisions.add('reject $uid by $reviewerUid: $reason');
}

void main() {
  late FakeAlertRepository alertRepo;
  late FakeVerificationRepository verificationRepo;
  late FakeReportRepository reportRepo;
  late FakeChatRepository chatRepo;
  late ProviderContainer container;

  List overridesFor(AppUser user) => [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository(user)),
        barangayRepositoryProvider.overrideWithValue(FakeBarangayRepository()),
        alertRepositoryProvider.overrideWith((ref) => alertRepo),
        reportRepositoryProvider.overrideWith((ref) => reportRepo),
        chatRepositoryProvider.overrideWith((ref) => chatRepo),
        verificationRepositoryProvider.overrideWith((ref) => verificationRepo),
        // A tiny real JPEG instead of opening the camera
        idPhotoPickerProvider.overrideWithValue((_, {selfie = false}) async => tinyJpeg),
      ];

  setUp(() {
    alertRepo = FakeAlertRepository();
    reportRepo = FakeReportRepository();
    chatRepo = FakeChatRepository();
    verificationRepo = FakeVerificationRepository();
    container = ProviderContainer(overrides: overridesFor(ana).cast());
  });
  tearDown(() => container.dispose());

  /// Waits for the fake session so auth-gated streams start.
  Future<void> signIn(ProviderContainer c) async {
    c.listen(currentUserProvider, (_, _) {});
    await c.read(authSessionProvider.future);
    await c.read(currentUserProvider.future);
  }

  /// Keeps auto-dispose providers alive and waits for their streams to emit.
  Future<void> load(ProviderListenable<Object?> provider) async {
    for (final p in [provider, barangaysProvider, alertsProvider, readAlertIdsProvider]) {
      container.listen(p, (_, _) {});
    }
    await signIn(container);
    await container.read(barangaysProvider.future);
    await container.read(alertsProvider.future);
    await container.read(readAlertIdsProvider.future);
  }

  group('seed data', () {
    test('barangays are complete and in range', () {
      expect(seedBarangays, hasLength(24));
      expect(seedBarangays.map((b) => b.name).toSet(), hasLength(24));
      for (final b in seedBarangays) {
        expect(['High', 'Medium', 'Low'], contains(b.riskLevel), reason: b.name);
        for (final r in [b.floodRisk, b.heatRisk]) {
          expect(r, inInclusiveRange(0, 1), reason: b.name);
        }
        expect(b.historicalTemperatures, hasLength(6), reason: b.name);
      }
    });

    test('alerts are flood or heat and point at real barangays', () {
      final names = seedBarangays.map((b) => b.name).toSet();
      for (final a in seedAlerts) {
        expect(names, contains(a.barangayName), reason: a.id);
        expect(['flood', 'heat'], contains(a.type), reason: a.id);
      }
    });
  });

  test('each sign-up step has one screen; only approved accounts get the app', () {
    expect(authRedirect(AuthStatus.unknown, '/dashboard'), isNull, reason: 'still restoring the session');
    expect(authRedirect(AuthStatus.signedOut, '/dashboard'), '/login');
    expect(authRedirect(AuthStatus.signedOut, '/pending'), '/login');
    expect(authRedirect(AuthStatus.signedOut, '/login'), isNull);
    expect(authRedirect(AuthStatus.unverified, '/dashboard'), '/verify');
    expect(authRedirect(AuthStatus.unverified, '/verify'), isNull);
    expect(authRedirect(AuthStatus.unapproved, '/dashboard'), '/pending');
    expect(authRedirect(AuthStatus.unapproved, '/reports'), '/pending');
    expect(authRedirect(AuthStatus.unapproved, '/pending'), isNull);
    expect(authRedirect(AuthStatus.approved, '/login'), '/dashboard');
    expect(authRedirect(AuthStatus.approved, '/pending'), '/dashboard');
    expect(authRedirect(AuthStatus.approved, '/messages/ana'), isNull);
  });

  test('auth status follows the session and the profile', () {
    const verified = (uid: 'x', email: 'x@x.ph', emailVerified: true);
    const unverified = (uid: 'x', email: 'x@x.ph', emailVerified: false);
    expect(authStatusOf(const AsyncLoading(), const AsyncData(null)), AuthStatus.unknown);
    expect(authStatusOf(const AsyncData(null), const AsyncData(null)), AuthStatus.signedOut);
    expect(authStatusOf(const AsyncData(unverified), const AsyncData(null)), AuthStatus.unverified);
    expect(authStatusOf(const AsyncData(verified), const AsyncData(null)), AuthStatus.unknown, reason: 'profile loading');
    expect(authStatusOf(const AsyncData(verified), const AsyncData(newcomer)), AuthStatus.unapproved);
    expect(authStatusOf(const AsyncData(verified), AsyncData(pendingNina)), AuthStatus.unapproved);
    expect(authStatusOf(const AsyncData(verified), const AsyncData(ana)), AuthStatus.approved);
    expect(authStatusOf(const AsyncData(verified), const AsyncData(staff)), AuthStatus.approved, reason: 'admins skip review');
  });

  test('push topics are valid FCM names for every barangay', () {
    expect(PushTopics.forBarangay('Sto. Niño'), 'barangay-sto-nino');
    expect(PushTopics.forBarangay('San Felipe Central'), 'barangay-san-felipe-central');
    final topics = seedBarangays.map((b) => PushTopics.forBarangay(b.name)).toSet();
    expect(topics, hasLength(24), reason: 'no two barangays may share a topic');
    for (final topic in topics) {
      expect(topic, matches(RegExp(r'^[a-zA-Z0-9-_.~%]{1,900}$')));
    }
    expect(PushTopics.forUser(ana), ['alerts'], reason: 'no barangay on file');
    expect(PushTopics.forUser(pendingNina), ['alerts', 'barangay-bued']);
  });

  test('new passwords must be strong', () {
    expect(passwordProblems('abc'), hasLength(4));
    expect(passwordProblems('password'), ['an uppercase letter', 'a number', 'a symbol']);
    expect(passwordProblems('Tanaw2026'), ['a symbol']);
    expect(passwordProblems('Tanaw#2026'), isEmpty);
  });

  test('age counts whole years and waits for the birthday', () {
    final birth = DateTime(2001, 4, 9);
    expect(AppUser.ageOn(birth, DateTime(2026, 4, 8)), 24);
    expect(AppUser.ageOn(birth, DateTime(2026, 4, 9)), 25);
    expect(AppUser.ageOn(DateTime(2004, 2, 29), DateTime(2026, 2, 28)), 21);
    expect(AppUser.formatDate(DateTime(2001, 4, 9)), '2001-04-09');
  });

  test('unverified accounts get no data streams', () async {
    final c = ProviderContainer(overrides: [
      authRepositoryProvider.overrideWithValue(FakeAuthRepository(ana, verified: false)),
    ]);
    addTearDown(c.dispose);
    c.listen(authUidProvider, (_, _) {});
    c.listen(currentUserProvider, (_, _) {}); // unlistened providers are paused
    await c.read(authSessionProvider.future);
    expect(c.read(authUidProvider), isNull);
    expect(await c.read(currentUserProvider.future), isNull);
  });

  test('dashboard stats add up', () async {
    await load(dashboardStatsProvider);
    final stats = container.read(dashboardStatsProvider).requireValue;

    expect(stats.totalBarangays, 24);
    expect(stats.highRiskCount + stats.mediumRiskCount + stats.lowRiskCount, 24);
    expect(stats.populationAtRisk, lessThanOrEqualTo(stats.totalPopulation));
    expect(stats.overallRiskScore, inInclusiveRange(0, 100));
  });

  test('read state starts empty, persists, and drives the unread count', () async {
    await load(unreadAlertsCountProvider);
    expect(container.read(unreadAlertsCountProvider), seedAlerts.length);

    await container.read(readAlertIdsProvider.notifier).markAsRead(['alert_001']);
    expect(container.read(unreadAlertsCountProvider), seedAlerts.length - 1);
    expect(alertRepo.saved, {'alert_001'});

    await container.read(readAlertIdsProvider.notifier).markAsRead(seedAlerts.map((a) => a.id));
    expect(container.read(unreadAlertsCountProvider), 0);
  });

  test('saved read state is restored', () async {
    alertRepo.saved = {'alert_002'};
    await load(alertListProvider);
    final read = container.read(alertListProvider).requireValue.where((a) => a.isRead);
    expect(read.map((a) => a.id), ['alert_002']);
  });

  test('filters narrow alerts and barangays', () async {
    await load(filteredAlertsProvider);
    container.read(alertTypeFilterProvider.notifier).setFilter('flood');
    final alerts = container.read(filteredAlertsProvider).requireValue;
    expect(alerts, isNotEmpty);
    expect(alerts.every((a) => a.type == 'flood'), isTrue);

    container.listen(filteredBarangaysProvider, (_, _) {});
    container.read(riskFilterProvider.notifier).setFilter('High');
    final high = container.read(filteredBarangaysProvider).requireValue;
    expect(high, isNotEmpty);
    expect(high.every((b) => b.riskLevel == 'High'), isTrue);
  });

  test('residents see their own reports, admins see all', () async {
    container.listen(reportsProvider, (_, _) {});
    await signIn(container);
    expect((await container.read(reportsProvider.future)).map((r) => r.id), ['r1']);

    final admin = ProviderContainer(overrides: overridesFor(staff).cast());
    addTearDown(admin.dispose);
    admin.listen(reportsProvider, (_, _) {});
    await signIn(admin);
    expect((await admin.read(reportsProvider.future)).map((r) => r.id), ['r1', 'r2']);
  });

  test('temperature months end at the current month and wrap the year', () {
    final feb = DateTime(2026, 2, 10);
    expect(
      [for (var i = 0; i < 6; i++) TemperatureLineChart.monthLabel(i, 6, feb)],
      ['Sep', 'Oct', 'Nov', 'Dec', 'Jan', 'Feb'],
    );
  });

  test('time ago labels', () {
    final now = DateTime(2026, 10, 18, 12);
    expect(AlertCard.timeAgo(now.subtract(const Duration(seconds: 20)), now), 'Just now');
    expect(AlertCard.timeAgo(now.subtract(const Duration(minutes: 15)), now), '15m ago');
    expect(AlertCard.timeAgo(now.subtract(const Duration(hours: 3)), now), '3h ago');
    expect(AlertCard.timeAgo(now.subtract(const Duration(days: 2)), now), '2d ago');
  });

  group('screens render', () {
    Future<void> pumpScreen(WidgetTester tester, Widget screen, {AppUser user = ana}) async {
      await tester.pumpWidget(ProviderScope(
        overrides: overridesFor(user).cast(),
        child: MaterialApp(
          theme: AppTheme.build(Brightness.light, font: (t) => t),
          darkTheme: AppTheme.build(Brightness.dark, font: (t) => t),
          home: screen,
        ),
      ));
      await tester.pump(); // let the fake streams emit
      await tester.pump();
      await tester.pump(const Duration(seconds: 1)); // and the FAB finish animating in
    }

    testWidgets('dashboard', (tester) async {
      await pumpScreen(tester, const DashboardScreen());
      expect(find.text('TANAW'), findsWidgets);
      expect(find.text('Overall risk score'), findsOneWidget);
      expect(find.text('Barangays'), findsOneWidget);
      expect(find.byTooltip('Account'), findsOneWidget);
    });

    testWidgets('alerts, then tapping one marks it read', (tester) async {
      await pumpScreen(tester, const AlertsScreen());
      expect(find.text('Mark all read'), findsOneWidget);
      expect(find.text('Earthquake'), findsNothing);

      await tester.tap(find.text(seedAlerts.first.title));
      await tester.pumpAndSettle();
      expect(alertRepo.saved, {seedAlerts.first.id});
      expect(find.text('Got it'), findsOneWidget);
    });

    testWidgets('a resident submits a flood report', (tester) async {
      await pumpScreen(tester, const ReportsScreen());
      expect(find.text('My reports'), findsWidgets);
      expect(find.text('Water rising near the bridge'), findsOneWidget);

      await tester.tap(find.text('New report'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send report'));
      await tester.pumpAndSettle();
      expect(find.text('Pick the barangay'), findsOneWidget);
      expect(find.text('Describe what you see'), findsOneWidget);
      expect(reportRepo.submitted, isEmpty);

      await tester.tap(find.text('Barangay'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bued').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextFormField, 'What is happening?'), '  Road flooded  ');
      await tester.tap(find.text('Send report'));
      await tester.pumpAndSettle();
      expect(reportRepo.submitted, [
        {'uid': 'ana', 'type': 'flood', 'barangay': 'Bued', 'details': 'Road flooded'},
      ]);
    });

    testWidgets('an admin sees every report', (tester) async {
      await pumpScreen(tester, const ReportsScreen(), user: staff);
      expect(find.text('All reports'), findsWidgets);
      expect(find.text('New report'), findsNothing);
      expect(find.text('Very hot at the market'), findsOneWidget);
    });

    testWidgets('a resident messages the MDRRMO', (tester) async {
      await pumpScreen(tester, const MessagesScreen());
      expect(find.text('MDRRMO Binalonan'), findsOneWidget);
      expect(find.text('Not yet, use the highway.'), findsOneWidget);
      expect(find.text('Call'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Thank you!');
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      expect(chatRepo.sent, ['Thank you!']);
    });

    testWidgets('verify screen resends the email and says when not verified yet', (tester) async {
      final auth = FakeAuthRepository(ana, verified: false);
      await tester.pumpWidget(ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(auth)],
        child: MaterialApp(theme: AppTheme.build(Brightness.light, font: (t) => t), home: const VerifyEmailScreen()),
      ));
      await tester.pump();
      expect(find.textContaining('ana@x.ph'), findsOneWidget);

      await tester.tap(find.text('Send the email again'));
      await tester.pump();
      expect(auth.verificationEmails, 1);

      await tester.tap(find.text("I've verified my email"));
      await tester.pump();
      await tester.pump(); // snackbar shows after the async check returns
      expect(find.textContaining('Not verified yet'), findsOneWidget);
    });

    testWidgets('a new resident submits their ID for review', (tester) async {
      tester.view.physicalSize = const Size(1080, 4000);
      tester.view.devicePixelRatio = 2.625;
      addTearDown(tester.view.reset);
      await pumpScreen(tester, const PendingScreen(), user: newcomer);
      expect(find.text('Verify your identity'), findsOneWidget);

      await tester.ensureVisible(find.text('Submit for review'));
      await tester.tap(find.text('Submit for review'));
      await tester.pump();
      expect(find.text('Pick your birthdate'), findsOneWidget);
      expect(find.text('Add a photo of your ID'), findsOneWidget);
      expect(find.text('Add a selfie holding your ID'), findsOneWidget);
      expect(find.text('You need to agree before submitting'), findsOneWidget);
      expect(verificationRepo.submitted, isEmpty);

      await tester.ensureVisible(find.text('Tap to choose'));
      await tester.tap(find.text('Tap to choose'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Barangay where you live'));
      await tester.tap(find.text('Barangay where you live'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bued').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('ID type'));
      await tester.tap(find.text('ID type'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('PhilSys National ID').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextFormField, 'ID number'), '1234-5678-9012');
      await tester.ensureVisible(find.text('Take photo'));
      await tester.tap(find.text('Take photo'));
      await tester.pump();
      await tester.ensureVisible(find.text('Take selfie'));
      await tester.tap(find.text('Take selfie'));
      await tester.pump();
      await tester.ensureVisible(find.text('I agree to the privacy notice'));
      await tester.tap(find.text('I agree to the privacy notice'));
      await tester.pump();
      await tester.ensureVisible(find.text('Submit for review'));
      await tester.tap(find.text('Submit for review'));
      await tester.pump();

      final s = verificationRepo.submitted.single;
      expect(s.name, 'Nina Santos');
      expect(s.barangay, 'Bued');
      expect(s.idType, 'PhilSys National ID');
      expect(s.idNumber, '1234-5678-9012');
      expect(s.idPhoto, isNotEmpty);
      expect(s.selfie, isNotEmpty);
    });

    testWidgets('a pending resident waits; a rejected one sees why', (tester) async {
      await pumpScreen(tester, const PendingScreen(), user: pendingNina);
      expect(find.text("We're checking your ID"), findsOneWidget);

      final rejected = AppUser(uid: 'nina', name: 'Nina Santos', email: 'nina@x.ph', status: 'rejected', statusNote: 'Photo is blurry');
      await pumpScreen(tester, const PendingScreen(), user: rejected);
      expect(find.textContaining('Photo is blurry'), findsOneWidget);
      expect(find.text('Submit for review'), findsOneWidget);

      // A stored ID type the dropdown doesn't offer must not crash the form
      final odd = AppUser(uid: 'nina', name: 'Nina Santos', email: 'nina@x.ph', status: 'rejected', idType: 'Library card');
      await pumpScreen(tester, const PendingScreen(), user: odd);
      expect(tester.takeException(), isNull);
      expect(find.text('ID type'), findsOneWidget);
    });

    testWidgets('an admin approves a sign-up', (tester) async {
      await pumpScreen(tester, const ReviewDetailScreen(uid: 'nina'), user: staff);
      await tester.pump(); // the photos load after the pending list
      expect(find.text('Nina Santos'), findsWidgets);
      expect(find.textContaining('2001-04-09'), findsOneWidget);
      expect(find.textContaining('1234-5678-9012'), findsOneWidget);
      expect(find.text('Selfie with ID'), findsOneWidget);

      await tester.tap(find.text('Approve'));
      await tester.pump();
      expect(verificationRepo.decisions, ['approve nina by staff']);
    });

    testWidgets('an admin can cancel a rejection, then reject with a reason', (tester) async {
      await pumpScreen(tester, const ReviewDetailScreen(uid: 'nina'), user: staff);
      await tester.pump();

      await tester.tap(find.text('Reject'));
      await tester.pumpAndSettle();
      expect(find.text('Reject this sign-up?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Reject this sign-up?'), findsNothing);
      expect(verificationRepo.decisions, isEmpty);

      await tester.tap(find.text('Reject'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Photo is blurry');
      await tester.tap(find.widgetWithText(FilledButton, 'Reject'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(verificationRepo.decisions, ['reject nina by staff: Photo is blurry']);
    });

    testWidgets('an admin sees the inbox', (tester) async {
      await pumpScreen(tester, const MessagesScreen(), user: staff);
      expect(find.text('Messages'), findsWidgets);
      expect(find.text('Ana Cruz'), findsOneWidget);
    });
  });
}
