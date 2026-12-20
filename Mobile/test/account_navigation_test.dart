import 'dart:convert';
import 'dart:typed_data';

import 'package:devondeck_mobile/api.dart';
import 'package:devondeck_mobile/main.dart';
import 'package:devondeck_mobile/profiles.dart' show Directory;
import 'package:devondeck_mobile/ui.dart';
import 'package:devondeck_mobile/visitor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'widget_test.dart' show SampleApi, user;

class AccountApi extends SampleApi {
  Json? complaint;
  Json? sentMessage;
  bool unavailable = false;
  int logoutRequests = 0;
  int senderId = 2;
  final developerProfile = <String, dynamic>{
    'id': 7,
    'userId': 99,
    'firstName': 'Nour',
    'lastName': 'Mejri',
    'featuredLanguages': <String>[],
    'otherLanguages': <String>[],
    'frameworks': <String>[],
    'libraries': <String>[],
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
      case '/auth/logout':
        logoutRequests++;
        return null;
      case '/recruiter/dashboard':
        return {'companyName': 'Atlas Studio', 'recentApplications': []};
      case '/recruiter/profile':
        if (unavailable) throw const ApiError('Unavailable');
        return {'companyName': 'Atlas Studio'};
      case '/profiles':
        return [developerProfile];
      case '/profiles/7':
        return developerProfile;
      case '/messages/99':
        if (method == 'POST') {
          sentMessage = {
            ...?data,
            'id': 42,
            'senderId': senderId,
            'recipientId': developerProfile['userId'],
            'sentAt': '2026-12-20T14:00:00Z',
          };
          return sentMessage;
        }
        return sentMessage == null ? <Json>[] : [sentMessage!];
      case '/reclamations':
        expect(method, 'POST');
        complaint = data;
        return null;
      default:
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
}

const company = {'role': 'RECRUITER', 'id': 2, 'email': 'team@example.com'};

Future<void> transition(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 450));
  await tester.pump();
}

void main() {
  testWidgets('Recruiter can message a developer from talent search', (
    tester,
  ) async {
    final api = AccountApi();
    addTearDown(api.close);
    await tester.pumpWidget(DevOnDeck(session: (api: api, user: company)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Search talent'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nour Mejri'));
    await tester.pumpAndSettle();
    expect(find.text('Message developer'), findsOneWidget);

    await tester.tap(find.text('Message developer'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Hello, are you available?');
    await tester.tap(find.byTooltip('Send message'));
    await tester.pumpAndSettle();

    expect(api.sentMessage?['content'], 'Hello, are you available?');
    expect(api.sentMessage?['recipientId'], 99);
  });

  testWidgets('Developer can message another developer from directory', (
    tester,
  ) async {
    final api = AccountApi()..senderId = 1;
    addTearDown(api.close);
    const developer = {
      'id': 1,
      'firstName': 'Nour',
      'lastName': 'Mejri',
      'role': 'DEVELOPER',
    };
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: Directory(api, viewer: developer)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nour Mejri'));
    await tester.pumpAndSettle();
    expect(find.text('Message developer'), findsOneWidget);

    await tester.tap(find.text('Message developer'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Hello from another developer.');
    await tester.tap(find.byTooltip('Send message'));
    await tester.pumpAndSettle();

    expect(api.sentMessage?['content'], 'Hello from another developer.');
    expect(api.sentMessage?['recipientId'], 99);
  });

  testWidgets('Sign out requires confirmation', (tester) async {
    final api = AccountApi();
    addTearDown(api.close);
    await tester.pumpWidget(DevOnDeck(session: (api: api, user: user)));
    await transition(tester);

    await tester.tap(find.text('Sign out'));
    await transition(tester);
    expect(find.text('Are you sure you want to sign out?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await transition(tester);
    expect(api.logoutRequests, 0);
    expect(find.byType(DeveloperWorkspace), findsOneWidget);

    await tester.tap(find.text('Sign out'));
    await transition(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
    await transition(tester);
    expect(api.logoutRequests, 1);
    expect(find.byType(VisitorScreen), findsOneWidget);
  });

  for (final account in [user, company]) {
    final role = account['role'];
    final recruiter = role == 'RECRUITER';

    for (final width in [320.0, 390.0, 1280.0]) {
      testWidgets('$role can return via the signed-in account at $width', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 900);
        addTearDown(tester.view.reset);
        final api = AccountApi();
        addTearDown(api.close);
        api.person!['photo'] =
            'data:image/jpeg;base64,${base64Encode(img.encodeJpg(img.Image(width: 2, height: 2)))}';
        await tester.pumpWidget(DevOnDeck(session: (api: api, user: account)));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Profile'));
        await tester.pumpAndSettle();
        final tab = tester
            .widget<NavigationBar>(find.byType(NavigationBar))
            .selectedIndex;
        expect(tab, greaterThan(0));
        expect(
          find.text(width < 540 ? 'Complaint' : 'Send a complaint'),
          findsOneWidget,
        );
        await tester.tap(find.byType(Logo));
        await transition(tester);
        expect(find.byType(VisitorScreen), findsOneWidget);
        expect(find.text('Sign in'), findsNothing);
        expect(find.byIcon(Icons.login), findsNothing);
        expect(find.text('Get started'), findsNothing);
        expect(find.text('Create developer account'), findsNothing);
        expect(find.text('Create organization account'), findsNothing);
        final button = find.byTooltip('Open my workspace');
        expect(
          find.descendant(
            of: button,
            matching: find.text(recruiter ? 'Atlas Studio' : 'Nour Mejri'),
          ),
          findsOneWidget,
        );
        final avatar = find.descendant(
          of: button,
          matching: recruiter ? find.text('AS') : find.byType(Image),
        );
        expect(avatar, findsOneWidget);
        if (width < 950) {
          await tester.tap(find.byIcon(Icons.menu));
          await transition(tester);
          expect(find.text('Sign in'), findsNothing);
          expect(find.text('Sign up'), findsNothing);
          expect(find.text('Send a complaint'), findsOneWidget);
          await tester.tap(find.text('Send a complaint'));
          await tester.pumpAndSettle();
          expect(find.text('Subject'), findsOneWidget);
          await tester.pageBack();
          // The home animation runs continuously, so wait for the route to exit.
          for (
            var i = 0;
            i < 20 && find.text('Subject').evaluate().isNotEmpty;
            i++
          ) {
            await tester.pump(const Duration(milliseconds: 80));
          }
          expect(find.text('Subject'), findsNothing);
        }
        await tester.tap(avatar.hitTestable());
        await tester.pumpAndSettle();
        expect(find.byType(VisitorScreen), findsNothing);
        expect(
          tester
              .widget<NavigationBar>(find.byType(NavigationBar))
              .selectedIndex,
          tab,
        );
        expect(find.text('Sign out'), findsOneWidget);
      });
    }

    testWidgets('$role submits a complaint using the current session', (
      tester,
    ) async {
      final api = AccountApi();
      addTearDown(api.close);
      await tester.pumpWidget(DevOnDeck(session: (api: api, user: account)));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.report_outlined));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Account help');
      await tester.enterText(
        find.byType(TextField).last,
        'Please review my account.',
      );
      await tester.ensureVisible(find.text('Send'));
      await tester.tap(find.text('Send'));
      await transition(tester);
      expect(api.complaint, {
        'subject': 'Account help',
        'message': 'Please review my account.',
      });
      expect(find.text('Complaint sent.'), findsOneWidget);
      expect(find.text('Sign out'), findsOneWidget);
    });
  }

  testWidgets('A profile error keeps the signed-in account available', (
    tester,
  ) async {
    final api = AccountApi()..unavailable = true;
    addTearDown(api.close);
    await tester.pumpWidget(DevOnDeck(session: (api: api, user: company)));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Logo));
    await transition(tester);
    expect(find.text('Sign in'), findsNothing);
    await tester.tap(find.text('team@example.com'));
    await tester.pumpAndSettle();
    expect(find.text('Sign out'), findsOneWidget);
  });
}
