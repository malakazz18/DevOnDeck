import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_test/flutter_test.dart';
import 'package:devondeck_mobile/api.dart';
import 'package:devondeck_mobile/main.dart';
import 'package:devondeck_mobile/visitor.dart';
import 'package:devondeck_mobile/documents.dart';
import 'package:devondeck_mobile/profiles.dart';
import 'package:image/image.dart' as img;

const user = {
  'firstName': 'Nour',
  'lastName': 'Mejri',
  'id': 1,
  'role': 'DEVELOPER',
};

class SampleApi extends Api {
  Json? person = {
    ...user,
    'biography': 'Data engineer',
    'featuredLanguages': ['Python'],
  };

  List<Json>? applications = <Json>[];
  final messages = <Json>[];
  final otherPeople = <Json>[];
  int pdfDownloads = 0;

  Json cv = {
    'fields': {'entries': []},
  };

  @override
  Future<dynamic> request(
    String path, {
    String method = 'GET',
    Json? data,
    Uint8List? pdf,
    String? filename,
    bool rawBytes = false,
  }) async {
    switch (path) {
      case '/profiles/me':
        if (method == 'DELETE') {
          person = null;
          return null;
        }

        if (data != null) {
          person = {...user, ...data};
        }

        if (person == null) {
          throw const ApiError('Missing', 404);
        }

        return person;

      case '/workspace':
        return {'profileViews': 12, 'entries': []};

      case '/applications/mine':
        return applications ?? (throw const ApiError('Unavailable'));

      case '/offers':
      case '/jobs':
      case '/developers':
        return <Json>[];

      case '/profiles':
        return [person!, ...otherPeople];

      case '/profiles/1':
        return person!;

      case '/workspace/cv':
        if (data != null) {
          cv = {'fields': data};
        }
        return cv;

      case '/workspace/cv/file':
        if (method == 'GET') {
          expect(rawBytes, isTrue);
          pdfDownloads++;
          return Uint8List.fromList('%PDF-test'.codeUnits);
        }
        expect(method, 'PUT');
        expect(pdf, isNotEmpty);
        cv['filename'] = filename;
        return cv;

      case '/workspace/cv/text':
        return 'Summary: Backend engineer\nSkills: Java, Spring Boot, SQL';

      case '/messages/contacts':
        return [
          {'id': 3, 'name': 'Salma'},
        ];

      case '/messages/3':
        if (data != null) {
          messages.add({...data, 'senderId': 1});
          return messages.last;
        }

        return messages;

      default:
        throw StateError(path);
    }
  }
}

void main() {
  testWidgets('Applications counts submissions independently of activity', (
    tester,
  ) async {
    final api = SampleApi()
      ..applications = [
        {'id': 1, 'offerId': 10, 'status': 'SENT'},
        {'id': 2, 'offerId': 11, 'status': 'ACCEPTED'},
      ];
    addTearDown(api.close);
    await tester.pumpWidget(DevOnDeck(session: (api: api, user: user)));
    await tester.pumpAndSettle();

    final tile = find.ancestor(
      of: find.text('Applications'),
      matching: find.byType(FractionallySizedBox),
    );
    Finder count(String value) =>
        find.descendant(of: tile, matching: find.text(value));

    expect(count('2'), findsOneWidget);
    final accepted = find.ancestor(
      of: find.text('Accepted'),
      matching: find.byType(FractionallySizedBox),
    );
    expect(find.descendant(of: accepted, matching: find.text('1')), findsOneWidget);
    for (final empty in [true, false]) {
      api.applications = empty ? <Json>[] : null;
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(count(empty ? '0' : '—'), findsOneWidget);
    }
  });

  testWidgets('People combines exact skills and text, then resets both', (
    tester,
  ) async {
    final api = SampleApi();
    api.person!['frameworks'] = ['Django'];
    api.otherPeople.addAll([
      {'firstName': 'Lina', 'skills': 'python, FastAPI'},
      {'firstName': 'Yassine', 'skills': 'Django, Jython'},
    ]);
    await tester.pumpWidget(DevOnDeck(session: (api: api, user: user)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('People'));
    await tester.pumpAndSettle();
    expect(find.text('3 results'), findsOneWidget);
    await tester.tap(find.text('Skills'));
    await tester.pumpAndSettle();
    for (final skill in ['Python', 'Django']) {
      await tester.tap(find.widgetWithText(FilterChip, skill));
      await tester.pumpAndSettle();
      expect(
        find.text(skill == 'Python' ? '2 results' : '1 result'),
        findsOneWidget,
      );
    }
    expect(find.text('Nour Mejri'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Lina');
    await tester.pumpAndSettle();
    expect(find.text('0 results'), findsOneWidget);
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(find.text('3 results'), findsOneWidget);
    expect(find.text('Lina'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Yassine'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Yassine'), findsOneWidget);
  });

  testWidgets('Checklist focuses the missing field and updates after save', (
    tester,
  ) async {
    final api = SampleApi();
    await tester.pumpWidget(DevOnDeck(session: (api: api, user: user)));
    await tester.pumpAndSettle();
    expect(find.textContaining('40%'), findsOneWidget);
    await tester.tap(find.text('Profile checklist (2/5)'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Education'));
    await tester.tap(find.text('Education'));
    await tester.pumpAndSettle();
    final education = find.byKey(const ValueKey('education'));
    final input = find.descendant(
      of: education,
      matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(input).focusNode.hasFocus, isTrue);
    await tester.enterText(education, 'ISG Bizerte');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
    expect(api.person!['education'], 'ISG Bizerte');
    expect(find.textContaining('60%'), findsOneWidget);
    expect(find.text('Profile checklist (3/5)'), findsOneWidget);
  });

  testWidgets('CV preview downloads once and renders one page at a time', (
    tester,
  ) async {
    final api = SampleApi();
    api.cv['filename'] = 'my-cv.pdf';
    final pages = <int>[];
    const channel = MethodChannel('devondeck/documents');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'renderCvPage');
      expect(call.arguments['bytes'], '%PDF-test'.codeUnits);
      pages.add(call.arguments['index'] as int);
      return {
        'image': img.encodePng(img.Image(width: 50, height: 75)),
        'count': 2,
      };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    Future<void> waitForPage() async {
      // Flutter decodes PNGs on an engine thread, outside the fake test clock.
      await tester.pump();
      for (
        var i = 0;
        i < 50 && find.byType(InteractiveViewer).evaluate().isEmpty;
        i++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(find.byType(InteractiveViewer), findsOneWidget);
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(DevOnDeck(session: (api: api, user: user)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('My CV'));
    await tester.pumpAndSettle();
    expect(api.pdfDownloads, 0);
    await tester.tap(find.text('Preview PDF'));
    await waitForPage();
    expect(find.text('Page 1 of 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Next page'));
    await waitForPage();
    expect(find.text('Page 2 of 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Previous page'));
    await waitForPage();
    expect(pages, [0, 1, 0]);
    expect(api.pdfDownloads, 1);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('my-cv.pdf'), findsOneWidget);
  });

  testWidgets('PDF import shows a draft and waits for review before saving', (
    tester,
  ) async {
    final api = SampleApi();

    addTearDown(api.close);

    const channel = MethodChannel('devondeck/documents');

    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'pdf');

      return {
        'name': 'sample.pdf',
        'bytes': Uint8List.fromList('%PDF-1.7'.codeUnits),
      };
    });

    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await tester.pumpWidget(
      MaterialApp(
        home: DeveloperWorkspace(api: api, user: user, onSignOut: () {}),
      ),
    );

    await tester.pumpAndSettle();

    await tester.tap(find.text('My CV'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Upload PDF'));
    await tester.pumpAndSettle();

    expect(find.text('Review import'), findsOneWidget);
    expect(api.person!['frameworks'], isNull);
    expect(find.text('Data engineer'), findsOneWidget);

    await tester.ensureVisible(find.text('Save profile'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();

    expect(api.person!['frameworks'], contains('Spring Boot'));

    expect(
      api.person!['featuredLanguages'],
      containsAll(['Python', 'Java', 'SQL']),
    );

    expect(find.text('sample.pdf'), findsOneWidget);
  });

  test('French CV preserves existing details and caps featured languages', () {
    final result = suggestions(
      'Profil: Architecte\nFormation: ISG Bizerte\nExpérience: Analyste chez Acme\nCompétences: JavaScript Python SQL Java Dart Swift Flutter React\nPortfolio: https://github.com/abc',
      {
        'biography': 'Keep this',
        'featuredLanguages': ['SQL'],
        'otherLanguages': ['Python'],
      },
    );

    expect(result.containsKey('biography'), isFalse);

    expect(result['education'], 'ISG Bizerte');

    expect(result['workExperience']['company'], 'Acme');

    expect(result['featuredLanguages'], hasLength(5));

    expect(result['otherLanguages'], contains('Python'));

    expect(result['frameworks'], contains('Flutter'));

    expect(result['libraries'], contains('React'));

    expect(result['portfolio'], 'https://github.com/abc');
  });

  test(
    'Profile validation rejects repeated languages and partial work entries',
    () {
      final p = <String, dynamic>{
        for (final key in groups.keys) key: <String>[],
      };

      expect(profileProblem(p), isNull);

      p['featuredLanguages'] = ['SQL'];
      p['otherLanguages'] = ['sql'];

      expect(profileProblem(p), isNotNull);

      p['otherLanguages'] = [];

      p['workExperience'] = {'role': 'Engineer'};

      expect(profileProblem(p), isNotNull);
    },
  );

  test('Photo matches backend JPEG limit', () {
    final data = compressPhoto(
      img.encodePng(img.Image(width: 100, height: 80)),
    );

    expect(data, startsWith('data:image/jpeg;base64,/9j/'));

    expect(data.length, lessThanOrEqualTo(100000));
  });

  // The animated visitor illustration never settles.
  Future<void> transition(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
  }

  testWidgets('Sign in links to both signup forms and back to visitors', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DevOnDeck());
    await transition(tester);
    await tester.tap(find.byIcon(Icons.login));
    await transition(tester);
    expect(find.text("Don't have an account yet?"), findsOneWidget);
    await tester.ensureVisible(find.text('Sign up'));
    await tester.pump();
    await tester.tap(find.text('Sign up'));
    await transition(tester);
    expect(find.text('Create your account'), findsOneWidget);

    for (final role in ['Developer', 'Recruiter']) {
      final choice = find.text("I'm a $role");

      await tester.ensureVisible(choice);
      await tester.tap(choice);
      await tester.pumpAndSettle();

      expect(find.text('Join as a $role'), findsOneWidget);

      expect(find.text('Create account'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
    }
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Welcome back.'), findsOneWidget);
    await tester.pageBack();
    await transition(tester);
    expect(find.byType(VisitorScreen), findsOneWidget);
  });

  testWidgets('Visitor menu and account buttons open the right signup route', (tester) async {
    await tester.pumpWidget(const DevOnDeck());
    await transition(tester);
    await tester.tap(find.byIcon(Icons.menu));
    await transition(tester);
    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    expect(find.text('Create your account'), findsOneWidget);
    await tester.tap(find.text('Already have an account? Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back.'), findsOneWidget);
    await tester.pageBack();
    await transition(tester);
    for (final role in ['Developer', 'Recruiter']) {
      final button = find.text(role == 'Developer'
          ? 'Create developer account'
          : 'Create organization account');
      await tester.ensureVisible(button);
      await tester.pump();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('Join as a $role'), findsOneWidget);
      await tester.pageBack();
      await transition(tester);
      expect(find.byType(VisitorScreen), findsOneWidget);
    }
  });

  testWidgets('Session expiry returns the workspace to visitors', (tester) async {
    final api = SampleApi();

    await tester.pumpWidget(DevOnDeck(session: (api: api, user: user)));

    await tester.pumpAndSettle();

    expect(find.byType(DeveloperWorkspace), findsOneWidget);

    api.onExpired!();
    await transition(tester);
    expect(find.byType(VisitorScreen), findsOneWidget);
  });

  testWidgets(
    'Developer workspace, directory, chat, CV, profile CRUD and logout',
    (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1;

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final api = SampleApi();

      addTearDown(api.close);

      var signedOut = false;

      await tester.pumpWidget(
        MaterialApp(
          home: DeveloperWorkspace(
            api: api,
            user: user,
            onSignOut: () => signedOut = true,
          ),
        ),
      );

      await tester.pumpAndSettle();

      Future<void> tap(String label) async {
        final f = find.text(label).last;

        await tester.pumpAndSettle();
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      expect(find.text('12'), findsOneWidget);

      // Directory
      await tap('People');
      await tap('Nour Mejri');

      expect(find.text('Developer profile'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // Messages
      await tap('Inbox');
      await tap('Salma');

      await tester.enterText(find.byType(TextField), 'Hello!');

      await tester.tap(find.byTooltip('Send message'));

      await tester.pumpAndSettle();

      expect(find.text('Hello!'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // CV
      await tap('My CV');
      await tap('Edit CV details');

      await tester.enterText(
        find.byType(TextFormField).first,
        'A short summary',
      );

      await tap('Save CV details');

      expect(find.text('A short summary'), findsOneWidget);

      // Profile
      await tap('Profile');
      await tap('Edit profile');

      await tester.enterText(
        find.byKey(const ValueKey('biography')),
        'New bio',
      );

      await tap('Save profile');

      expect(api.person!['biography'], 'New bio');

      // Delete profile
      await tap('Delete profile');
      await tap('Delete profile');

      expect(api.person, isNull);

      // Create profile
      await tap('Create profile');
      await tap('Save profile');

      expect(api.person, isNotNull);

      // Logout
      await tap('Sign out');

      expect(signedOut, isTrue);
    },
  );
}
