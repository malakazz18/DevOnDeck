
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'api.dart';
import 'documents.dart';
import 'ui.dart';

bool isOpenOffer(Json offer, String today) {
  final deadline = str(offer['deadline']);
  return offer['status'] == 'PUBLISHED' &&
      (deadline.isEmpty || deadline.compareTo(today) >= 0);
}

Future<List<Json>?> loadListings(Api api, String path) async {
  try {
    return await api.list(path);
  } on ApiError {
    return null;
  }
}

// Keep the source through sign-in because both tables can contain the same ID.
Future<({List<Json> items, bool partial})> publicJobs(Api api, {DateTime? now}) async {
  final (offers, jobs) = await (
    loadListings(api, '/offers'),
    loadListings(api, '/jobs'),
  ).wait;
  if (offers == null && jobs == null) {
    throw const ApiError('Could not load jobs. Please try again.');
  }
  final date = (now ?? DateTime.now()).toIso8601String().split('T').first;
  return (
    items: <Json>[
      for (final offer in offers ?? <Json>[])
        if (isOpenOffer(offer, date)) {...offer, 'source': 'offer'},
      for (final job in jobs ?? <Json>[]) {...job, 'source': 'job'},
    ],
    partial: offers == null || jobs == null,
  );
}

Future<void> applyForJob(
  BuildContext context,
  Api api,
  Json job, {
  bool isOffer = false,
}) async {
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _JobApplicationSheet(
      api: api,
      job: job,
      isOffer: isOffer,
    ),
  );
  if (sent == true && context.mounted) {
    notice(context, 'Application sent for "${str(job['title'])}".');
  }
}

class _JobApplicationSheet extends StatefulWidget {
  final Api api;
  final Json job;
  final bool isOffer;

  const _JobApplicationSheet({
    required this.api,
    required this.job,
    required this.isOffer,
  });

  @override
  State<_JobApplicationSheet> createState() => _JobApplicationSheetState();
}

class _JobApplicationSheetState extends State<_JobApplicationSheet> {
  final _letter = TextEditingController();
  late final Future<Json> _cv = _loadCv();
  Uint8List? _pdf;
  String? _filename;
  String? _error;
  bool _sending = false;

  Future<Json> _loadCv() async =>
      await widget.api.request('/workspace/cv') as Json;

  bool _hasCv(Json cv) {
    final fields = cv['fields'] is Map
        ? Map<String, dynamic>.from(cv['fields'] as Map)
        : <String, dynamic>{};
    final entries = fields['entries'] as List? ?? [];
    return str(cv['filename']).isNotEmpty ||
        entries.isNotEmpty ||
        ['summary', 'experience', 'education', 'skills']
            .any((field) => str(fields[field]).isNotEmpty);
  }

  Future<void> _choosePdf() async {
    try {
      final file = await pickDocument('pdf');
      if (!mounted || file == null) return;

      final bytes = file['bytes'] as Uint8List;
      if (bytes.length < 5 ||
          bytes.length > cvLimitBytes ||
          String.fromCharCodes(bytes.take(5)) != '%PDF-') {
        setState(() {
          _error = 'Choose a valid PDF up to $cvLimitMb MB.';
        });
        return;
      }

      setState(() {
        _pdf = bytes;
        _filename = str(file['name']);
        _error = null;
      });
    } on ApiError catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    }
  }

  Future<void> _send() async {
    if (_sending) return;

    setState(() {
      _sending = true;
      _error = null;
    });

    try {
      final cv = await _cv;
      if (!_hasCv(cv) && _pdf == null) {
        setState(() => _error = 'Add your CV or attach a PDF to apply.');
        return;
      }

      if (_pdf != null) {
        await widget.api.request(
          '/workspace/cv/file',
          method: 'PUT',
          filename: _filename,
          pdf: _pdf,
        );
      }

      await widget.api.request(
        '/applications',
        method: 'POST',
        data: _applicationData(
          widget.job,
          _letter.text.trim(),
          isOffer: widget.isOffer,
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } on ApiError catch (error) {
      if (!mounted) return;
      setState(() {
        _error = switch (error.status) {
          400 => 'Add your CV in "My CV" or attach a PDF to apply.',
          403 => 'You are not allowed to apply to this offer.',
          404 => 'This offer is no longer available.',
          409 => 'You have already applied to this offer.',
          413 => 'Choose a PDF up to $cvLimitMb MB.',
          _ => error.message,
        };
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _letter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .9,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 4, 20, 16 + keyboardInset),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'APPLICATION',
                        style: TextStyle(
                          color: muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _sending
                          ? null
                          : () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                      tooltip: 'Close',
                    ),
                  ],
                ),
                Text(
                  str(widget.job['title']),
                  style: titleStyle.copyWith(fontSize: 25),
                ),
                const SizedBox(height: 4),
                Text(
                  'Your application will be sent to the organization.',
                  style: TextStyle(color: muted),
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      Text(
                        'Cover letter (optional)',
                        style: titleStyle.copyWith(fontSize: 16),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _letter,
                        maxLength: 3000,
                        maxLines: 6,
                        minLines: 4,
                        decoration: const InputDecoration(
                          hintText: 'Introduce yourself in a few lines',
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'YOUR CV',
                        style: TextStyle(
                          color: muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _cvPanel(),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _sending
                            ? null
                            : () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        onPressed: _sending ? null : _send,
                        icon: _sending
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.send),
                        label: Text(
                          _sending ? 'Sending…' : 'Send my application',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _cvPanel() => FutureBuilder<Json>(
    future: _cv,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const LinearProgressIndicator();
      }
      if (snapshot.hasError) {
        return Text(
          'Could not check your saved CV: ${snapshot.error}',
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        );
      }

      final cv = snapshot.data ?? {};
      final filename = _filename ?? str(cv['filename']);
      final hasCv = _hasCv(cv);
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: paper,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ink.withAlpha(35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  filename.isNotEmpty
                      ? Icons.picture_as_pdf_outlined
                      : Icons.description_outlined,
                  color: ink,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _filename != null
                        ? 'Selected: $filename'
                        : filename.isNotEmpty
                        ? 'On file: $filename'
                        : hasCv
                        ? 'Your saved CV profile will be sent.'
                        : 'Add a CV to apply for this offer.',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _sending ? null : _choosePdf,
              icon: const Icon(Icons.upload_file),
              label: Text(
                filename.isEmpty ? 'Choose a PDF' : 'Replace PDF',
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'PDF only, up to $cvLimitMb MB',
              style: TextStyle(color: muted, fontSize: 12),
            ),
          ],
        ),
      );
    },
  );
}

Json _applicationData(Json job, String coverLetter, {required bool isOffer}) {
  final rawId = job['id'];
  final match = rawId is String
      ? RegExp(r'^(offer|job)-(\d+)$').firstMatch(rawId)
      : null;

  if (match != null) {
    final id = int.parse(match.group(2)!);
    return {
      match.group(1) == 'offer' ? 'offerId' : 'jobId': id,
      'coverLetter': coverLetter,
    };
  }
  if (rawId is int) {
    return {
      isOffer ? 'offerId' : 'jobId': rawId,
      'coverLetter': coverLetter,
    };
  }
  if (rawId is String) {
    final id = int.tryParse(rawId);
    if (id != null) {
      return {
        isOffer ? 'offerId' : 'jobId': id,
        'coverLetter': coverLetter,
      };
    }
  }
  throw const ApiError('This job offer could not be identified.');
}

class JobsScreen extends StatelessWidget {
  final Api api;
  const JobsScreen(this.api, {super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Jobs')),
    body: Loaded(
      () => Future.wait([api.list('/jobs'), api.list('/applications/mine')]),
      (data, refresh) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: pad,
        children: [
          heading('My applications'),
          if (data[1].isEmpty) const Text('No applications yet.'),
          for (final a in data[1])
            ListTile(
              title: Text(str(a['jobTitle'])),
              subtitle: Text('${str(a['companyName'])}, ${str(a['status'])}'),
                  ),
          heading('Open jobs'),
          if (data[0].isEmpty) const Text('No jobs yet.'),
          for (final job in data[0])
            ListTile(
              title: Text(str(job['title'])),
              subtitle: Text(
                '${str(job['companyName'])}, ${str(job['location'])}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await applyForJob(context, api, job);
                await refresh();
              },
            ),
        ],
      ),
    ),
  );
}