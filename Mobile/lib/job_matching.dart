import 'package:flutter/material.dart';

import 'api.dart';
import 'jobs.dart';
import 'ui.dart';

typedef JobMatch = ({
  Json listing,
  bool isOffer,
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
  final listings = <({Json listing, bool isOffer})>[
    for (final offer in offers)
      if (offer['status'] == 'PUBLISHED' &&
          (str(offer['deadline']).isEmpty ||
              str(offer['deadline']).compareTo(date) >= 0))
        (listing: offer, isOffer: true),
    for (final job in jobs) (listing: job, isOffer: false),
  ];
  for (final item in listings) {
    final job = item.listing;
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
      isOffer: item.isOffer,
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
  const RecommendedJobs(this.state, this.api, {super.key});

  final AsyncSnapshot<MatchReport?> state;
  final Api api;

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
        for (final match in report.jobs.take(3)) _job(context, match),
        if (report.jobs.length > 3)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text('More matches (${report.jobs.length - 3})'),
            children: [
              for (final match in report.jobs.skip(3)) _job(context, match),
            ],
          ),
      ],
    );
  }

  Widget _job(BuildContext context, JobMatch match) {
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
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _showJobOpportunity(context, api, match),
                icon: const Icon(Icons.send_outlined),
                label: const Text('Apply now'),
              ),
            ),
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

Future<void> _showJobOpportunity(
  BuildContext context,
  Api api,
  JobMatch match,
) async {
  final apply = await showDialog<bool>(
    context: context,
    builder: (_) => _JobOpportunityDialog(match: match),
  );
  if (apply == true && context.mounted) {
    await applyForJob(
      context,
      api,
      match.listing,
      isOffer: match.isOffer,
    );
  }
}

class _JobOpportunityDialog extends StatelessWidget {
  final JobMatch match;

  const _JobOpportunityDialog({required this.match});

  @override
  Widget build(BuildContext context) {
    final job = match.listing;
    final required = job['requiredSkills'] is List
        ? (job['requiredSkills'] as List).map(str).where((skill) => skill.isNotEmpty).toList()
        : words(str(job['requiredSkills']));
    final details = ['contractType', 'location', 'workMode']
        .map((key) => str(job[key]))
        .where((value) => value.isNotEmpty)
        .toList();

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 580,
          maxHeight: MediaQuery.sizeOf(context).height * .86,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 20),
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      onPressed: () => Navigator.pop(context, false),
                      tooltip: 'Close',
                      icon: const Icon(Icons.close),
                    ),
                  ),
                  Text(
                    'JOB OPPORTUNITY',
                    style: TextStyle(
                      color: muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    str(job['title']),
                    style: titleStyle.copyWith(fontSize: 25),
                  ),
                  if (str(job['companyName']).isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      str(job['companyName']),
                      style: TextStyle(color: muted),
                    ),
                  ],
                  if (details.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        for (final detail in details) _detailTag(detail),
                      ],
                    ),
                  ],
                  const SizedBox(height: 18),
                  const Divider(height: 1),
                  const SizedBox(height: 16),
                  Text(
                    'About the position',
                    style: titleStyle.copyWith(fontSize: 19),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    str(job['description']).isEmpty
                        ? 'No description provided.'
                        : str(job['description']),
                    style: TextStyle(color: muted, height: 1.6),
                  ),
                  if (required.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(
                      'Required skills',
                      style: titleStyle.copyWith(fontSize: 19),
                    ),
                    const SizedBox(height: 10),
                    chips(required),
                  ],
                  if (str(job['deadline']).isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text(
                      'Apply by ${str(job['deadline'])}',
                      style: TextStyle(color: muted),
                    ),
                  ],
                ],
              ),
            ),
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(18, 0, 18, 18),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: sky,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Interested in this opportunity?',
                    style: titleStyle.copyWith(fontSize: 19),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Send your CV and a personal message with your application.',
                    style: TextStyle(color: ink.withAlpha(190), height: 1.5),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Apply now'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _detailTag(String text) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
  decoration: BoxDecoration(
    color: butter,
    borderRadius: BorderRadius.circular(8),
  ),
  child: Text(
    text,
    style: const TextStyle(
      color: ink,
      fontSize: 12,
      fontWeight: FontWeight.w700,
    ),
  ),
);
