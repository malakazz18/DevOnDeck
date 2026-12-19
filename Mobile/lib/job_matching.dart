import 'package:flutter/material.dart';

import 'api.dart';
import 'ui.dart';

typedef JobMatch = ({
  Json listing,
  List<String> matched,
  List<String> missing,
  int percent,
});

typedef MatchReport = ({List<JobMatch> jobs, String summary, String warning});

const _aliases = [
  ['javascript', 'js'],
  ['typescript', 'ts'],
  ['postgresql', 'postgres'],
  ['react', 'react.js', 'reactjs'],
  ['node.js', 'nodejs'],
  ['vue.js', 'vuejs', 'vue'],
  ['next.js', 'nextjs'],
  ['spring boot', 'springboot'],
  ['c#', 'c sharp', 'csharp'],
  ['.net', 'dotnet'],
  ['power bi', 'powerbi'],
  ['go', 'golang'],
];

String _normalize(String text) =>
    text.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

List<String> _names(String skill) => _aliases.firstWhere(
  (names) => names.contains(skill),
  orElse: () => [skill],
);

String cvContent(Json fields, String pdf) => [
  for (final key in ['skills', 'summary', 'experience', 'education'])
    str(fields[key]),
  for (final entry in fields['entries'] ?? []) ...[
    str(entry['title']),
    str(entry['description']),
  ],
  pdf,
].join('\n').trim();

List<JobMatch> rankJobs({
  required List<Json> offers,
  required List<Json> jobs,
  required List<String> skills,
  required String cv,
  DateTime? today,
}) {
  final date = (today ?? DateTime.now()).toIso8601String().split('T').first;
  final profile = skills.map(_normalize).where((s) => s.isNotEmpty).toSet();
  final text = _normalize(cv);
  if (profile.isEmpty && text.isEmpty) return [];

  // Whole terms keep JavaScript, C++ and MySQL from implying Java, C or SQL.
  final found = <String, bool>{};
  bool hasSkill(String term) {
    if (profile.contains(term)) return true;
    const boundary = r'[\p{L}\p{N}_+#]';
    return RegExp(
      '(?<!$boundary)${RegExp.escape(term)}(?!$boundary)',
      unicode: true,
    ).hasMatch(text);
  }

  final matches = <JobMatch>[];
  for (final job in [
    for (final offer in offers)
      if (offer['status'] == 'PUBLISHED' &&
          (str(offer['deadline']).isEmpty ||
              str(offer['deadline']).compareTo(date) >= 0))
        offer,
    ...jobs,
  ]) {
    final raw = job['requiredSkills'];
    final required = raw is List ? raw.map(str) : words(str(raw));
    final seen = <String>{};
    final matched = <String>[];
    final missing = <String>[];
    for (final skill in required) {
      if (skill.isEmpty) continue;
      final names = _names(_normalize(skill));
      if (!seen.add(names.first)) continue;
      final hit = found.putIfAbsent(names.first, () => names.any(hasSkill));
      (hit ? matched : missing).add(skill);
    }
    if (matched.isEmpty) continue;
    final percent = (100 * matched.length / seen.length).round();
    matches.add((
      listing: job,
      matched: matched,
      missing: missing,
      percent: missing.isNotEmpty && percent == 100 ? 99 : percent,
    ));
  }
  matches.sort((a, b) {
    final byScore = b.percent.compareTo(a.percent);
    return byScore != 0
        ? byScore
        : b.matched.length.compareTo(a.matched.length);
  });
  return matches;
}

Future<MatchReport?> loadJobMatches(Api api, Json? profile) async {
  final warnings = <String>[];

  Future<List<Json>?> listings(String path) async {
    try {
      return await api.list(path);
    } on ApiError {
      return null;
    }
  }

  Future<String> readCv() async {
    final Json cv;
    try {
      cv = await api.request('/workspace/cv');
    } on ApiError {
      warnings.add('Could not load your saved CV.');
      return '';
    }
    var pdf = '';
    if (str(cv['filename']).isNotEmpty) {
      try {
        pdf = str(await api.request('/workspace/cv/text'));
      } on ApiError {
        // The saved fields are still usable when a PDF cannot be read.
      }
      if (pdf.isEmpty) {
        warnings.add('PDF text unavailable. Using saved details only.');
      }
    }
    return cvContent(cv['fields'] ?? <String, dynamic>{}, pdf);
  }

  final (offers, jobs, cv) = await (
    listings('/offers'),
    listings('/jobs'),
    readCv(),
  ).wait;
  if (offers == null && jobs == null) {
    return null;
  }
  if (offers == null || jobs == null) {
    warnings.add('Some offers are unavailable.');
  }
  final skills = profile == null
      ? <String>[]
      : tags(profile).where((s) => s.trim().isNotEmpty).toList();
  final sources = [if (skills.isNotEmpty) 'profile', if (cv.isNotEmpty) 'CV'];
  final matches = rankJobs(
    offers: offers ?? [],
    jobs: jobs ?? [],
    skills: skills,
    cv: cv,
  );
  return (
    jobs: matches,
    summary: sources.isEmpty
        ? 'Add skills to your profile or CV to see job matches.'
        : matches.isEmpty
        ? 'No matching jobs yet. Matches use skills from your ${sources.join(' and ')}.'
        : 'Based on required skills found in your ${sources.join(' and ')}.',
    warning: warnings.join(' '),
  );
}

class RecommendedJobs extends StatelessWidget {
  const RecommendedJobs(this.state, {super.key});

  final AsyncSnapshot<MatchReport?> state;

  @override
  Widget build(BuildContext context) {
    if (state.connectionState != ConnectionState.done) {
      return const LinearProgressIndicator();
    }
    final report = state.data;
    if (report == null) {
      return const Text('Could not load matches. Pull down to try again.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(report.summary, style: const TextStyle(color: muted)),
        if (report.warning.isNotEmpty) Text(report.warning),
        for (final match in report.jobs.take(3)) _job(match),
        if (report.jobs.length > 3)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text('More matches (${report.jobs.length - 3})'),
            children: [for (final match in report.jobs.skip(3)) _job(match)],
          ),
      ],
    );
  }

  Widget _job(JobMatch match) {
    final job = match.listing;
    final meta = ['companyName', 'location', 'workMode', 'contractType']
        .map((key) => str(job[key]))
        .where((value) => value.isNotEmpty)
        .join(' · ');
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Material(
        color: card,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: ink.withAlpha(26)),
        ),
        child: ExpansionTile(
          shape: const Border(),
          collapsedShape: const Border(),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          title: Text(
            str(job['title']),
            style: titleStyle.copyWith(fontSize: 19),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (meta.isNotEmpty) Text(meta),
              const SizedBox(height: 8),
              Text(
                '${match.percent}% match',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: match.percent / 100,
                backgroundColor: sky,
                color: ink,
                borderRadius: radius,
              ),
            ],
          ),
          children: [
            gap,
            Text(
              '${match.matched.length} of ${match.matched.length + match.missing.length} skills matched',
            ),
            const SizedBox(height: 6),
            chips(match.matched),
            if (match.missing.isNotEmpty) ...[
              gap,
              Text('Missing skills: ${match.missing.join(', ')}'),
            ],
            if (str(job['description']).isNotEmpty) ...[
              gap,
              Text(str(job['description'])),
            ],
            if (str(job['deadline']).isNotEmpty) ...[
              gap,
              Text('Apply by ${job['deadline']}'),
            ],
          ],
        ),
      ),
    );
  }
}
