import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'api.dart';
import 'documents.dart';
import 'profiles.dart';
import 'ui.dart';

const sections = {
  'summary': 'Summary',
  'experience': 'Experience',
  'education': 'Education',
  'skills': 'Skills',
};
const categories = {
  'work': 'Work',
  'study': 'Education',
  'project': 'Project',
  'certificate': 'Certificate',
};

class CvScreen extends StatefulWidget {
  final Api api;
  final Json user;
  const CvScreen(this.api, this.user, {super.key});
  @override
  State<CvScreen> createState() => _CvState();
}

class _CvState extends State<CvScreen> {
  bool busy = false;
  Future<void> importPdf({
    required bool upload,
    required Future<void> Function() refresh,
  }) async {
    if (busy) return;
    setState(() => busy = true);
    var uploaded = false;
    try {
      if (upload) {
        final file = await pickDocument('pdf');
        if (file == null || !mounted) return;
        final bytes = file['bytes'] as Uint8List;
        if (bytes.length > 5 * 1024 * 1024 ||
            bytes.length < 5 ||
            String.fromCharCodes(bytes.take(5)) != '%PDF-') {
          throw const ApiError('Choose a valid PDF up to 5 MB.');
        }
        await widget.api.request(
          '/workspace/cv/file',
          method: 'PUT',
          filename: file['name'],
          pdf: bytes,
        );
        uploaded = true;
      }
      final text = await widget.api.request('/workspace/cv/text') as String;
      final profile = await widget.api.profile();
      final found = suggestions(text, profile ?? {});
      if (!mounted) return;
      if (found.isEmpty) {
        notice(
          context,
          'No new fields detected. You can edit your profile manually.',
        );
        return;
      }
      final saved = await open<bool>(
        context,
        ProfileEditor(widget.api, widget.user, profile, suggested: found),
      );
      if (saved == true && mounted) notice(context, 'Profile updated.');
    } catch (e) {
      if (mounted) notice(context, uploaded ? 'PDF saved. $e' : e);
    } finally {
      if (mounted) setState(() => busy = false);
      if (uploaded && mounted) await refresh();
    }
  }

  @override
  Widget build(
    BuildContext context,
  ) => Loaded(() => widget.api.request('/workspace/cv'), (cv, refresh) {
    final fields = cv['fields'] as Json;
    final entries = (fields['entries'] as List? ?? []).cast<Json>();
    final name = str(cv['filename']);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: pad,
      children: [
        heading('My CV'),
        panel([
          const Icon(Icons.picture_as_pdf_outlined, size: 32),
          gap,
          Text(
            name.isEmpty ? 'Import your CV' : name,
            style: titleStyle.copyWith(fontSize: 20),
          ),
          const Text(
            'PDF up to 5 MB. Review suggested profile updates after upload.',
          ),
          gap,
          FilledButton.icon(
            onPressed: busy
                ? null
                : () => importPdf(upload: true, refresh: refresh),
            icon: const Icon(Icons.upload_file),
            label: Text(name.isEmpty ? 'Upload PDF' : 'Replace PDF'),
          ),
          if (name.isNotEmpty)
            TextButton(
              onPressed: busy
                  ? null
                  : () => importPdf(upload: false, refresh: refresh),
              child: const Text('Review profile suggestions'),
            ),
          if (busy) ...[gap, const LinearProgressIndicator()],
        ], color: sky),
        heading('CV details'),
        if (sections.keys.every((k) => str(fields[k]).isEmpty) &&
            entries.isEmpty)
          const Text('Add your education, work, projects and certificates.'),
        for (final e in sections.entries)
          if (str(fields[e.key]).isNotEmpty) ...[
            gap,
            Text(e.value, style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(fields[e.key]),
          ],
        for (final e in entries) ...[
          gap,
          panel([
            Text(
              categories[e['category']] ?? '',
              style: const TextStyle(color: muted),
            ),
            Text(str(e['title']), style: titleStyle.copyWith(fontSize: 19)),
            Text(
              [
                e['organization'],
                e['location'],
              ].map(str).where((v) => v.isNotEmpty).join(' · '),
            ),
            if (str(e['startMonth']).isNotEmpty ||
                str(e['endMonth']).isNotEmpty)
              Text(
                [
                  e['startMonth'],
                  e['endMonth'],
                ].map(str).where((v) => v.isNotEmpty).join(' – '),
              ),
            if (str(e['description']).isNotEmpty) ...[
              gap,
              Text(e['description']),
            ],
          ]),
        ],
        gap,
        OutlinedButton.icon(
          onPressed: busy
              ? null
              : () async {
                  if (await open<bool>(context, CvEditor(widget.api, fields)) ==
                      true) {
                    await refresh();
                  }
                },
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Edit CV details'),
        ),
      ],
    );
  });
}

class CvEditor extends StatefulWidget {
  final Api api;
  final Json fields;
  const CvEditor(this.api, this.fields, {super.key});
  @override
  State<CvEditor> createState() => _CvEditorState();
}

class _CvEditorState extends State<CvEditor> {
  late final Json draft = {...widget.fields};
  late final entries = [
    for (final e in widget.fields['entries'] ?? []) Json.from(e),
  ];
  bool saving = false;
  Future<void> save() async {
    setState(() => saving = true);
    try {
      await widget.api.request(
        '/workspace/cv',
        method: 'PUT',
        data: {...draft, 'entries': entries},
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> edit([int? index]) async {
    final entry = <String, dynamic>{
      if (index == null) 'category': 'work' else ...entries[index],
    };
    final form = GlobalKey<FormState>();
    final accepted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(index == null ? 'Add entry' : 'Edit entry'),
        content: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: entry['category'],
                  items: [
                    for (final c in categories.entries)
                      DropdownMenuItem(value: c.key, child: Text(c.value)),
                  ],
                  onChanged: (v) => entry['category'] = v,
                ),
                for (final f in {
                  'title': 'Title',
                  'organization': 'Organization',
                  'location': 'Location',
                  'startMonth': 'Start (YYYY-MM)',
                  'endMonth': 'End (YYYY-MM)',
                  'description': 'Description',
                }.entries) ...[
                  gap,
                  TextFormField(
                    initialValue: str(entry[f.key]),
                    decoration: InputDecoration(
                      labelText: f.value,
                      counterText: '',
                    ),
                    maxLength: switch (f.key) {
                      'description' => 3000,
                      'location' => 120,
                      'startMonth' || 'endMonth' => 7,
                      _ => 180,
                    },
                    maxLines: f.key == 'description' ? 4 : 1,
                    onChanged: (v) => entry[f.key] = v.trim(),
                    validator: (value) {
                      if (f.key == 'title' && str(value).isEmpty) {
                        return 'Enter a title.';
                      }
                      if (f.key.endsWith('Month') &&
                          str(value).isNotEmpty &&
                          !RegExp(
                            r'^\d{4}-(0[1-9]|1[0-2])$',
                          ).hasMatch(str(value))) {
                        return 'Use YYYY-MM.';
                      }
                      if (f.key == 'endMonth' &&
                          str(value).isNotEmpty &&
                          str(value).compareTo(str(entry['startMonth'])) < 0) {
                        return 'Check the date order.';
                      }
                      return null;
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
    if (accepted == true && mounted) {
      setState(() {
        if (index == null) {
          entries.add(entry);
        } else {
          entries[index] = entry;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Edit CV details')),
    body: SafeArea(
      child: AbsorbPointer(
        absorbing: saving,
        child: SingleChildScrollView(
          padding: pad,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final e in sections.entries) ...[
                TextFormField(
                  initialValue: str(draft[e.key]),
                  maxLength: 10000,
                  minLines: 2,
                  maxLines: 6,
                  decoration: InputDecoration(
                    labelText: e.value,
                    counterText: '',
                  ),
                  onChanged: (v) => draft[e.key] = v,
                ),
                gap,
              ],
              heading('Entries'),
              for (var i = 0; i < entries.length; i++)
                ListTile(
                  title: Text(str(entries[i]['title'])),
                  subtitle: Text(categories[entries[i]['category']] ?? ''),
                  onTap: () => edit(i),
                  trailing: IconButton(
                    tooltip: 'Remove entry',
                    onPressed: () => setState(() => entries.removeAt(i)),
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                ),
              if (entries.length < 100)
                OutlinedButton.icon(
                  onPressed: () => edit(),
                  icon: const Icon(Icons.add),
                  label: const Text('Add entry'),
                ),
              gap,
              FilledButton(
                onPressed: saving ? null : save,
                child: const Text('Save CV details'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
