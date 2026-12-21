import 'dart:typed_data';
import 'dart:ui' as ui;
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
        if (bytes.length > cvLimitBytes ||
            bytes.length < 5 ||
            String.fromCharCodes(bytes.take(5)) != '%PDF-') {
          throw const ApiError('Choose a valid PDF up to $cvLimitMb MB.');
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
            'PDF up to $cvLimitMb MB. Review suggested profile updates after upload.',
          ),
          gap,
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (name.isNotEmpty)
                FilledButton.icon(
                  onPressed: busy
                      ? null
                      : () => open(context, _CvPreview(widget.api, name)),
                  icon: const Icon(Icons.visibility_outlined),
                  label: const Text('Preview PDF'),
                ),
              OutlinedButton.icon(
                onPressed: busy
                    ? null
                    : () => importPdf(upload: true, refresh: refresh),
                icon: const Icon(Icons.upload_file),
                label: Text(name.isEmpty ? 'Upload PDF' : 'Replace PDF'),
              ),
            ],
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

class _CvPreview extends StatefulWidget {
  final Api api;
  final String name;
  const _CvPreview(this.api, this.name);

  @override
  State<_CvPreview> createState() => _CvPreviewState();
}

class _CvPreviewState extends State<_CvPreview> {
  Uint8List? pdf;
  ui.Image? image;
  int index = 0, count = 0;
  String? error;

  @override
  void initState() {
    super.initState();
    loadPage(0);
  }

  @override
  void dispose() {
    image?.dispose();
    super.dispose();
  }

  Future<void> loadPage(int next) async {
    setState(() {
      index = next;
      image?.dispose();
      image = null;
      error = null;
    });
    try {
      pdf ??=
          await widget.api.request('/workspace/cv/file', rawBytes: true)
              as Uint8List;
      if (!mounted) return;
      final page = await renderCvPage(pdf!, index);
      if (!mounted) return;
      final decoded = await decodeImageFromList(page.image);
      if (!mounted) {
        decoded.dispose();
        return;
      }
      setState(() {
        image = decoded;
        count = page.count;
      });
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is ApiError
              ? e.message
              : 'Unable to display this page.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.name, overflow: TextOverflow.ellipsis)),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: error != null
                  ? Padding(
                      padding: pad,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(error!, textAlign: TextAlign.center),
                          gap,
                          OutlinedButton(
                            onPressed: () => loadPage(index),
                            child: const Text('Try again'),
                          ),
                        ],
                      ),
                    )
                  : image == null
                  ? const CircularProgressIndicator()
                  : InteractiveViewer(
                      key: ValueKey(index),
                      maxScale: 5,
                      child: RawImage(image: image, fit: BoxFit.contain),
                    ),
            ),
          ),
          if (count > 0)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Previous page',
                  onPressed: index > 0 && (image != null || error != null)
                      ? () => loadPage(index - 1)
                      : null,
                  icon: const Icon(Icons.chevron_left),
                ),
                Text('Page ${index + 1} of $count'),
                IconButton(
                  tooltip: 'Next page',
                  onPressed:
                      index + 1 < count && (image != null || error != null)
                      ? () => loadPage(index + 1)
                      : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
        ],
      ),
    ),
  );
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
