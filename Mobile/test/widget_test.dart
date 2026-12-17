import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_test/flutter_test.dart';
import 'package:devondeck_mobile/api.dart';
import 'package:devondeck_mobile/main.dart';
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

  final messages = <Json>[];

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

      case '/profiles':
        return [person!];

      case '/profiles/1':
        return person!;

      case '/workspace/cv':
        if (data != null) {
          cv = {'fields': data};
        }
        return cv;

      case '/workspace/cv/file':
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

  testWidgets('Both signup forms open from the start screen', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DevOnDeck());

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
  });

  testWidgets('Session expiry returns the workspace to signup', (tester) async {
    final api = SampleApi();

    await tester.pumpWidget(DevOnDeck(session: (api: api, user: user)));

    await tester.pumpAndSettle();

    expect(find.byType(DeveloperWorkspace), findsOneWidget);

    api.onExpired!();

    await tester.pumpAndSettle();

    expect(find.text('Create your account'), findsOneWidget);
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
