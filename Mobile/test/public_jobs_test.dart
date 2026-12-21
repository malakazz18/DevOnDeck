import 'package:devondeck_mobile/api.dart';
import 'package:devondeck_mobile/jobs.dart';
import 'package:flutter_test/flutter_test.dart';

class ListingsApi extends Api {
  final unavailable = <String>{};

  @override
  Future<List<Json>> list(String path) async {
    if (unavailable.contains(path)) throw const ApiError('Unavailable');
    if (path == '/jobs') return [{'id': 8, 'title': 'Older listing'}];
    return [
      {'id': 8, 'status': 'PUBLISHED', 'deadline': '2026-12-20'},
      {'id': 9, 'status': 'PUBLISHED', 'deadline': '2026-12-19'},
      {'id': 10, 'status': 'DRAFT'},
      {'id': 11, 'status': 'CLOSED'},
      {'id': 12, 'status': 'PUBLISHED'},
    ];
  }
}

void main() {
  final today = DateTime(2026, 12, 20);
  test('public jobs keep both sources, overlapping IDs and deadline day', () async {
    final api = ListingsApi();
    addTearDown(api.close);
    final result = await publicJobs(api, now: today);
    expect(result.partial, isFalse);
    expect(result.items.map((item) => (item['source'], item['id'])), [
      ('offer', 8),
      ('offer', 12),
      ('job', 8),
    ]);
  });

  test('public jobs tolerate one failed source and report a full outage', () async {
    final api = ListingsApi()..unavailable.add('/offers');
    addTearDown(api.close);
    final result = await publicJobs(api, now: today);
    expect(result.partial, isTrue);
    expect(result.items.single['source'], 'job');
    api.unavailable.add('/jobs');
    await expectLater(publicJobs(api, now: today), throwsA(isA<ApiError>()));
  });
}
