import 'dart:typed_data';

import 'package:devondeck_mobile/api.dart';
import 'package:devondeck_mobile/main.dart';
import 'package:devondeck_mobile/notifications.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'account_navigation_test.dart' show AccountApi, company;
import 'widget_test.dart' show user;

class FeedApi extends AccountApi {
  final alerts = <Json>[];
  int developerCalls = 0;
  int recruiterCalls = 0;
  int applicantCalls = 0;
  bool offline = false;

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
      case '/workspace':
        developerCalls++;
        return {
          'profileViews': 1,
          'entries': [
            {'kind': 'INTERVIEW', 'title': 'Other activity'},
            for (final alert in alerts) {...alert, 'kind': 'NOTIFICATION'},
          ],
        };
      case '/recruiter/notifications':
        recruiterCalls++;
        if (offline) throw const ApiError('Unavailable');
        return [...alerts];
      case '/recruiter/applications':
        applicantCalls++;
        return <Json>[];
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

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder.hitTestable());
  await tester.pumpAndSettle();
}

void main() {
  for (final recruiter in [false, true]) {
    final role = recruiter ? 'recruiter' : 'developer';
    testWidgets(
      '$role bell opens the right feed and only links to existing screens',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 780);
        addTearDown(tester.view.reset);
        final api = FeedApi();
        addTearDown(api.close);
        api.alerts.addAll([
          {
            'title': 'New message',
            'detail': 'You have mail',
            'link': '/$role-dashboard/messages',
            'createdAt': '2026-12-20T13:00:00',
          },
          {
            'title': recruiter ? 'New application' : 'Application accepted',
            'detail': 'Application update',
            'link': '/$role-dashboard/applications',
          },
        ]);
        await tester.pumpWidget(
          DevOnDeck(session: (api: api, user: recruiter ? company : user)),
        );
        await tester.pumpAndSettle();
        final bell = find.byTooltip('Notifications');
        await tap(tester, bell);
        expect(find.text('Other activity'), findsNothing);
        expect(find.text('You have mail'), findsOneWidget);
        expect(recruiter ? api.developerCalls : api.recruiterCalls, 0);
        await tap(tester, find.text('New message'));
        expect(
          tester
              .widget<NavigationBar>(find.byType(NavigationBar))
              .selectedIndex,
          3,
        );
        expect(find.text('Salma'), findsOneWidget);
        await tap(tester, bell);
        if (recruiter) {
          await tap(tester, find.text('Application update'));
          expect(
            tester
                .widget<NavigationBar>(find.byType(NavigationBar))
                .selectedIndex,
            2,
          );
          expect(find.text('No applications received yet.'), findsOneWidget);
          await tap(tester, bell);
          await tap(tester, find.text('Application update'));
          expect(api.applicantCalls, 2);
        } else {
          expect(find.text('Application accepted'), findsOneWidget);
          expect(find.byType(NotificationsScreen), findsOneWidget);
          final alert = find.ancestor(
            of: find.text('Application accepted'),
            matching: find.byType(ListTile),
          );
          expect(tester.widget<ListTile>(alert).onTap, isNull);
        }
      },
    );
  }

  testWidgets('Developer activity uses the same notification routes', (
    tester,
  ) async {
    final api = FeedApi();
    addTearDown(api.close);
    api.alerts.add({
      'title': 'New message',
      'link': '/developer-dashboard/messages',
    });
    await tester.pumpWidget(DevOnDeck(session: (api: api, user: user)));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('New message'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tap(tester, find.text('New message'));
    expect(find.text('Salma'), findsOneWidget);
  });

  testWidgets('Feed retries, refreshes and stops polling after leaving', (
    tester,
  ) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final api = FeedApi()..offline = true;
    addTearDown(api.close);
    await tester.pumpWidget(DevOnDeck(session: (api: api, user: company)));
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip('Notifications'));
    api.offline = false;
    await tap(tester, find.text('Try again'));
    expect(find.text('No notifications yet.'), findsOneWidget);
    api.alerts.add({'title': 'News', 'link': '/unrecognized'});
    await tester.pump(const Duration(seconds: 15));
    await tester.pumpAndSettle();
    expect(api.recruiterCalls, greaterThanOrEqualTo(3));
    expect(find.text('News'), findsOneWidget);
    expect(tester.widget<ListTile>(find.byType(ListTile)).onTap, isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();
    final count = api.recruiterCalls;
    await tester.pump(const Duration(seconds: 16));
    expect(api.recruiterCalls, count);
  });

  test('Only known local routes for this role are accepted', () {
    expect(
      notificationTarget('/messages?from=email', recruiter: false),
      NotificationTarget.inbox,
    );
    expect(
      notificationTarget('/applications/', recruiter: true),
      NotificationTarget.applications,
    );
    for (final link in [
      '',
      '/recruiter-dashboard/applications',
      '/developer-dashboard/applications',
      '/applications',
      'https://example.com/messages',
      '//other/messages',
      '/admin',
    ]) {
      expect(notificationTarget(link, recruiter: false), isNull);
    }
  });

  test('API errors use server details and endpoint-specific fallbacks', () {
    ApiError conflict(String path, [String body = '']) =>
        ApiError.fromResponse(409, path, body);
    expect(conflict('/applications').message, contains('already applied'));
    expect(
      conflict('/profiles/me').message,
      contains('profile already exists'),
    );
    expect(conflict('/auth/register/developer').message, contains('account'));
    expect(
      conflict('/offers', '<html>Oops</html>').message,
      isNot(contains('profile')),
    );
    expect(
      conflict('/offers', '{"message":"Offer already closed."}').message,
      'Offer already closed.',
    );
    expect(
      conflict('/offers', '{"detail":"Update failed."}').message,
      'Update failed.',
    );
    expect(
      ApiError.fromResponse(401, '/auth/signin', '{}').message,
      'Incorrect email or password.',
    );
    expect(ApiError.fromResponse(404, '/applications', 'invalid').status, 404);
    expect(
      ApiError.fromResponse(
        500,
        '/jobs',
        '{"message":"internal details"}',
      ).message,
      isNot(contains('internal details')),
    );
  });
}
