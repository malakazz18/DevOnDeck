import 'dart:typed_data';
import 'package:devondeck_mobile/api.dart';
import 'package:devondeck_mobile/job_matching.dart';
import 'package:devondeck_mobile/main.dart';
import 'package:devondeck_mobile/ui.dart';
import 'package:devondeck_mobile/visitor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'widget_test.dart' show SampleApi, user;

const bio =
    'I design interfaces for people who switch between Arabic and French '
    'throughout the day. I work closely with designers and test the experience '
    'on a variety of devices with different screen sizes.';

class MatchApi extends SampleApi {
  bool unreadable = false;
  bool offline = false;
  int extractions = 0;
  Json? submittedApplication;

  @override
  Future<List<Json>> list(String path) async {
    if (path == '/offers' || path == '/jobs') {
      if (offline || path == '/jobs') throw const ApiError('Unavailable');
      return [
        {
          'id': 6,
          'title': 'Platform engineer',
          'companyName': 'Example',
          'status': 'PUBLISHED',
          'description': 'Develop data services.',
          'requiredSkills': ['Python', 'Dart', 'Java', 'Rust'],
        },
      ];
    }
    return super.list(path);
  }

  @override
  Future<dynamic> request(
    String path, {
    String method = 'GET',
    Json? data,
    Uint8List? pdf,
    String? filename,
    bool rawBytes = false,
  }) {
    if (path == '/applications' && method == 'POST') {
      submittedApplication = data;
      return Future.value({'id': 7});
    }
    if (path == '/workspace/cv/text') {
      extractions++;
      if (unreadable) throw const ApiError('Unreadable', 422);
    }
    return super.request(
      path,
      method: method,
      data: data,
      pdf: pdf,
      filename: filename,
      rawBytes: rawBytes,
    );
  }
}

class CardApi extends Api {
  @override
  Future<List<Json>> list(String path) async => path == '/developers'
      ? [
          {
            'firstName': 'Mariem',
            'lastName': 'Jaziri',
            'education': 'BSc in Computer Science',
            'biography': bio,
            'skills': ['Accessibility', 'Figma', 'Playwright', 'TypeScript'],
          },
          {'firstName': 'Amal', 'biography': 'Short bio.'},
          {
            'firstName': 'Amine',
            'skills': ['Dart'],
          },
        ]
      : [];
}

void main() {
  test('Ranks both APIs by distinct skills and skips inactive offers', () {
    final offer = {
      'id': 3,
      'status': 'PUBLISHED',
      'deadline': '2026-12-19',
      'requiredSkills': ['SQL', 'React.js', 'React', 'Dart'],
    };
    final matches = rankJobs(
      today: DateTime(2026, 12, 19),
      skills: [' sql '],
      cv: cvContent({
        'entries': [
          {'description': 'Developed ReactJS dashboards'},
        ],
      }, 'Used JS'),
      offers: [
        offer,
        {...offer, 'status': 'DRAFT'},
        {...offer, 'status': 'CLOSED'},
        {...offer, 'deadline': '2026-12-18'},
      ],
      jobs: [
        {'id': 3, 'requiredSkills': 'JavaScript, SQL, SQL'},
        {'requiredSkills': ''},
      ],
    );
    expect(matches.map((j) => j.percent), [100, 67]);
    expect(matches.last.missing, ['Dart']);
    expect(matches.last.matched, ['SQL', 'React.js']);
  });

  test('Matches whole words, punctuation and aliases', () {
    final matches = rankJobs(
      offers: [],
      jobs: [
        {'requiredSkills': 'Java, SQL, C, C#, C++, .NET, Node.js'},
      ],
      skills: [],
      cv: 'JavaScript MySQL C# C++ dotnet NodeXjs',
    );
    expect(matches.single.percent, 43);
    expect(matches.single.missing, ['Java', 'SQL', 'C', 'Node.js']);
  });

  test(
    'Handles partial data and only reads a PDF if one is attached',
    () async {
      final api = MatchApi();
      addTearDown(api.close);
      final empty = await loadJobMatches(api, null);
      expect(empty!.jobs, isEmpty);
      expect(api.extractions, 0);
      api.unreadable = true;
      api.cv['filename'] = 'scan.pdf';
      api.cv['fields'] = <String, dynamic>{'skills': 'Dart'};
      final report = await loadJobMatches(api, api.person);
      expect(report!.jobs.single.percent, 50);
      expect(report.warning, contains('PDF'));
      expect(report.warning, contains('offers'));
      api.offline = true;
      expect(await loadJobMatches(api, api.person), isNull);
    },
  );

  testWidgets('Home displays CV matches, skills and full offer details', (
    tester,
  ) async {
    final api = MatchApi();
    addTearDown(api.close);
    api.cv['filename'] = 'resume.pdf';
    api.cv['fields'] = <String, dynamic>{'skills': 'Dart'};
    await tester.pumpWidget(DevOnDeck(session: (api: api, user: user)));
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    expect(find.text('75% match'), findsOneWidget);
    await tester.ensureVisible(find.text('Platform engineer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Platform engineer'));
    await tester.pumpAndSettle();
    expect(find.text('Missing skills: Rust'), findsOneWidget);
    expect(find.text('Develop data services.'), findsOneWidget);
    expect(api.extractions, 1);
    await tester.ensureVisible(find.text('Apply now'));
    await tester.tap(find.text('Apply now'));
    await tester.pumpAndSettle();
    expect(find.text('JOB OPPORTUNITY'), findsOneWidget);
    expect(find.text('Required skills'), findsOneWidget);
    await tester.tap(find.text('Apply now').last);
    await tester.pumpAndSettle();
    expect(find.text('YOUR CV'), findsOneWidget);
    await tester.tap(find.text('Send my application'));
    await tester.pumpAndSettle();
    expect(api.submittedApplication, {
      'offerId': 6,
      'coverLetter': '',
    });
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    api.cv['fields']['skills'] = 'Rust, Dart';
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('100% match'), findsOneWidget);
  });

  testWidgets('Workspace resumes the selected job application after sign-in', (
    tester,
  ) async {
    final api = MatchApi();
    api.cv['fields'] = <String, dynamic>{'skills': 'SQL'};
    addTearDown(api.close);
    var handled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: DeveloperWorkspace(
          api: api,
          user: user,
          onSignOut: null,
          pendingApplication: {
            'source': 'job',
            'id': 6,
            'title': 'Legacy platform engineer',
            'companyName': 'Example',
          },
          onPendingApplicationHandled: () => handled = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(handled, isTrue);
    expect(find.text('APPLICATION'), findsOneWidget);
    expect(find.text('Legacy platform engineer'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Send my application'));
    await tester.tap(find.text('Send my application'));
    await tester.pumpAndSettle();
    expect(api.submittedApplication, {'jobId': 6, 'coverLetter': ''});
  });

  testWidgets('Logo opens the main menu and returns to the signed-in profile', (
    tester,
  ) async {
    final api = SampleApi();
    addTearDown(api.close);
    await tester.pumpWidget(DevOnDeck(session: (api: api, user: user)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Logo));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byType(VisitorScreen), findsOneWidget);
    await tester.tap(find.text('Back to workspace'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Edit profile'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
  });

  for (final width in [390.0, 734.0, 1280.0]) {
    testWidgets('Developer cards leave room for wrapping skills at $width', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 900);
      addTearDown(tester.view.reset);
      final api = CardApi();
      addTearDown(api.close);
      var opened = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme,
          home: VisitorScreen(api: api, onSignIn: () => opened = true),
        ),
      );
      await tester.pump();
      final description = find.text(bio);
      final firstTag = find.text('Accessibility');
      final skills = find
          .ancestor(of: firstTag, matching: find.byType(Wrap))
          .first;
      final action = find
          .widgetWithText(OutlinedButton, 'View full profile')
          .first;
      expect(
        tester.getTopLeft(skills).dy - tester.getBottomLeft(description).dy,
        greaterThanOrEqualTo(9.99),
      );
      expect(
        tester.getTopLeft(action).dy,
        greaterThan(tester.getBottomLeft(skills).dy),
      );
      expect(find.text('TypeScript'), findsOneWidget);
      expect(find.text('View full profile'), findsNWidgets(3));
      await tester.ensureVisible(action);
      await tester.pump();
      await tester.tap(action);
      await tester.pump();
      expect(opened, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
