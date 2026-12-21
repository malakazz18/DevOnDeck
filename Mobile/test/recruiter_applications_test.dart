
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:devondeck_mobile/api.dart';
import 'package:devondeck_mobile/recruiter_applications.dart';

// ============================================
// SIMULATION DU BACKEND SPRING BOOT
// ============================================

class RecruiterTestApi extends Api {
  final List<Json> applications = [
    {
      'id': 1,
      'applicantId': 10,
      'firstName': 'Test',
      'lastName': 'Candidate',
      'jobTitle': 'BI Developer',
      'status': 'SENT',
      'appliedAt': '2026-12-17T10:00:00',
    },
    {
      'id': 2,
      'applicantId': 20,
      'firstName': 'Alex',
      'lastName': 'Martin',
      'jobTitle': 'Java Developer',
      'status': 'REJECTED',
      'appliedAt': '2026-12-17T11:00:00',
    },
  ];

  bool cvDownloaded = false;

  // Simuler la récupération des candidatures
  @override
  Future<List<Json>> getRecruiterApplications() async {
    return applications.map((application) => Json.of(application)).toList();
  }

  // Simuler les détails du candidat
  @override
  Future<Json> getApplicationDetails(int id) async {
    final application = applications.firstWhere((a) => a['id'] == id);

    return {
      'application': Json.of(application),
      'email': 'candidate@example.com',
      'phone': '12345678',
      'coverLetter': 'I am interested in this job.',
      'cv': {
        'summary': 'Business Intelligence student',
        'skills': 'Python, SQL, Power BI',
        'experience': 'Internship',
        'education': 'Computer Science',
        'entries': [],
        'filename': 'candidate-cv.pdf',
        'hasDocument': true,
      },
    };
  }

  // Simuler la modification du statut
  @override
  Future<Json> updateApplicationStatus(int id, String status) async {
    final application = applications.firstWhere((a) => a['id'] == id);

    application['status'] = status;

    return Json.of(application);
  }

  // Simuler le téléchargement des octets du PDF
  @override
  Future<Uint8List> downloadApplicationCV(int id) async {
    cvDownloaded = true;

    return Uint8List.fromList([37, 80, 68, 70, 45]);
  }
}

// ============================================
// TESTS DE NOTRE FONCTIONNALITE DEV-13
// ============================================

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // TEST 1 : Affichage des candidatures
  testWidgets('Display recruiter applications', (tester) async {
    final api = RecruiterTestApi();

    await tester.binding.setSurfaceSize(const Size(800, 1600));

    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: RecruiterApplications(api: api)),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Manage Applications'), findsOneWidget);

    expect(find.text('Test Candidate'), findsOneWidget);

    expect(find.text('Alex Martin'), findsOneWidget);

    expect(find.text('View application'), findsNWidgets(2));
  });

  // TEST 2 : Recherche d'un candidat
  testWidgets('Search recruiter applications', (tester) async {
    final api = RecruiterTestApi();

    await tester.binding.setSurfaceSize(const Size(800, 1600));

    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: RecruiterApplications(api: api)),
      ),
    );

    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Alex');

    await tester.pumpAndSettle();

    expect(find.text('Alex Martin'), findsOneWidget);

    expect(find.text('Test Candidate'), findsNothing);
  });

  // TEST 3 : Filtrage par statut
  testWidgets('Filter applications by status', (tester) async {
    final api = RecruiterTestApi();

    await tester.binding.setSurfaceSize(const Size(800, 1600));

    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: RecruiterApplications(api: api)),
      ),
    );

    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButton<String>));

    await tester.pumpAndSettle();

    await tester.tap(find.text('Rejected').last);

    await tester.pumpAndSettle();

    expect(find.text('Alex Martin'), findsOneWidget);

    expect(find.text('Test Candidate'), findsNothing);
  });

  // TEST 4 : Consulter les détails
  testWidgets('View application details', (tester) async {
    final api = RecruiterTestApi();

    await tester.binding.setSurfaceSize(const Size(800, 1800));

    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: RecruiterApplications(api: api)),
      ),
    );

    await tester.pumpAndSettle();

    await tester.tap(find.text('View application').first);

    await tester.pumpAndSettle();

    expect(find.text('Application Details'), findsOneWidget);

    expect(find.text('candidate@example.com'), findsOneWidget);

    expect(find.text('I am interested in this job.'), findsOneWidget);

    expect(find.text('Python, SQL, Power BI'), findsOneWidget);
  });

  // TEST 5 : Modifier le statut
  testWidgets('Rejection can be reversed but acceptance is final', (tester) async {
    final api = RecruiterTestApi();

    await tester.binding.setSurfaceSize(const Size(800, 1800));

    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: RecruiterApplicationDetails(api: api, applicationId: 1),
      ),
    );

    await tester.pumpAndSettle();

    // Refuser
    await tester.ensureVisible(find.text('Reject'));

    await tester.tap(find.text('Reject'));

    await tester.pumpAndSettle();

    expect(api.applications.first['status'], 'REJECTED');

    expect(find.text('Rejected'), findsOneWidget);

    // Remettre en attente
    await tester.ensureVisible(find.text('Set as pending'));

    await tester.tap(find.text('Set as pending'));

    await tester.pumpAndSettle();

    expect(api.applications.first['status'], 'SENT');

    expect(find.text('Pending'), findsOneWidget);

    // Accepter
    await tester.ensureVisible(find.text('Accept'));

    await tester.tap(find.text('Accept'));

    await tester.pumpAndSettle();

    expect(api.applications.first['status'], 'ACCEPTED');

    expect(find.text('Accepted'), findsOneWidget);

    expect(find.text('Accept'), findsNothing);
    expect(find.text('Reject'), findsNothing);
    expect(find.text('Set as pending'), findsNothing);
  });

  // TEST 6 : Télécharger le CV
  testWidgets('Download candidate CV', (tester) async {
    final api = RecruiterTestApi();

    bool saved = false;

    const channel = MethodChannel('devondeck/documents');

    await tester.binding.setSurfaceSize(const Size(800, 1800));

    addTearDown(() => tester.binding.setSurfaceSize(null));

    // Simuler l'enregistrement Android
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      if (call.method == 'savePdf') {
        expect(call.arguments['filename'], 'candidate-cv.pdf');

        expect(call.arguments['bytes'], orderedEquals([37, 80, 68, 70, 45]));

        saved = true;

        return true;
      }

      return null;
    });

    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      );
    });

    await tester.pumpWidget(
      MaterialApp(
        home: RecruiterApplicationDetails(api: api, applicationId: 1),
      ),
    );

    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Download CV'));

    await tester.tap(find.text('Download CV'));

    await tester.pumpAndSettle();

    expect(api.cvDownloaded, isTrue);

    expect(saved, isTrue);

    expect(find.text('CV downloaded successfully.'), findsOneWidget);
  });
}
