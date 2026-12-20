// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'api.dart';
import 'ui.dart';
import 'documents.dart';
import 'messages.dart';

const groups = {
  'featuredLanguages': 'Top languages (up to 5)',
  'otherLanguages': 'Other languages',
  'frameworks': 'Frameworks',
  'libraries': 'Libraries',
};
const textFields = {
  'experience': 'Professional title',
  'biography': 'About me',
  'education': 'Education',
  'portfolio': 'Portfolio URL',
  'skills': 'Other skills',
};

String? profileProblem(Json p) {
  if (p['featuredLanguages'].length > 5) {
    return 'Choose up to five top languages.';
  }
  final all = <String>{};
  for (final key in groups.keys) {
    for (final value in p[key]) {
      if (value.length > 80) {
        return 'Each skill or language must fit in 80 characters.';
      }
      if (key.toLowerCase().endsWith('languages') &&
          !all.add(value.toLowerCase())) {
        return 'List each language only once.';
      }
    }
  }
  final w = p['workExperience'];
  if (w != null && (str(w['role']).isEmpty || str(w['company']).isEmpty)) {
    return 'Enter both company and role.';
  }
  final url = str(p['portfolio']);
  if (url.isNotEmpty && !(Uri.tryParse(url)?.hasAuthority ?? false)) {
    return 'Include https:// in your portfolio URL.';
  }
  return null;
}

class MyProfile extends StatelessWidget {
  final Api api;
  final Json user;
  const MyProfile(this.api, this.user, {super.key});
  @override
  Widget build(BuildContext context) => Loaded(api.profile, (p, refresh) {
    Future<void> edit() async {
      if (await open<bool>(context, ProfileEditor(api, user, p)) == true) {
        await refresh();
      }
    }

    Future<void> remove() async {
      final yes = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Delete your profile?'),
          content: const Text(
            'This permanently removes your developer profile from the directory. Your account, CV and messages stay available.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete profile'),
            ),
          ],
        ),
      );
      if (yes != true || !context.mounted) return;
      try {
        await api.request('/profiles/me', method: 'DELETE');
        await refresh();
      } catch (e) {
        if (context.mounted) notice(context, e);
      }
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: pad,
      children: [
        heading('My profile'),
        if (p == null)
          panel([
            Text(fullName(user), style: titleStyle),
            gap,
            const Text(
              'Create your developer profile to appear in the directory.',
            ),
          ])
        else
          ...profileDetails(p),
        gap,
        FilledButton.icon(
          onPressed: edit,
          icon: const Icon(Icons.edit_outlined),
          label: Text(p == null ? 'Create profile' : 'Edit profile'),
        ),
        if (p != null)
          TextButton(
            onPressed: remove,
            child: const Text(
              'Delete profile',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
      ],
    );
  });
}

void openDeveloperProfile(
  BuildContext context,
  Api api,
  int id, {
  Json? viewer,
}) {
  open<void>(
    context,
    Scaffold(
      appBar: AppBar(title: const Text('Developer profile')),
      body: Loaded(() => api.request('/profiles/$id'), (detail, _) {
        final userId = detail['userId'];
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: pad,
          children: [
            ...profileDetails(detail),
            if (['DEVELOPER', 'RECRUITER'].contains(viewer?['role']) &&
                userId != null &&
                userId != viewer?['id']) ...[
              gap,
              FilledButton.icon(
                onPressed: () => open<void>(
                  context,
                  Thread(api, viewer!, {
                    'id': userId,
                    'name': fullName(detail),
                  }),
                ),
                icon: const Icon(Icons.message_outlined),
                label: const Text('Message developer'),
              ),
            ],
          ],
        );
      }),
    ),
  );
}

List<Widget> profileDetails(Json p) {
  final w = p['workExperience'];
  return [
    panel([
      avatar(fullName(p), photo: p['photo'], size: 72),
      gap,
      Text(fullName(p), style: titleStyle),
      if (str(p['experience']).isNotEmpty) Text(p['experience']),
      if (str(p['biography']).isNotEmpty) ...[gap, Text(p['biography'])],
    ], color: sky),
    if (tags(p).isNotEmpty) ...[heading('Skills'), chips(tags(p))],
    if (w != null) ...[
      heading('Work experience'),
      panel([
        Text(
          str(w['role']),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        Text(str(w['company'])),
        if (str(w['duties']).isNotEmpty) ...[gap, Text(w['duties'])],
      ]),
    ],
    if (str(p['education']).isNotEmpty) ...[
      heading('Education'),
      Text(p['education']),
    ],
    if (str(p['portfolio']).isNotEmpty) ...[
      heading('Portfolio'),
      SelectableText(p['portfolio']),
    ],
  ];
}

class Directory extends StatefulWidget {
  final Api api;
  final Json? viewer;
  const Directory(this.api, {this.viewer, super.key});
  @override
  State<Directory> createState() => _DirectoryState();
}

class _DirectoryState extends State<Directory> {
  final search = TextEditingController();
  final selected = <String>{};
  bool showSkills = false;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => Loaded(() => widget.api.list('/profiles'), (people, refresh) {
    final query = search.text.trim().toLowerCase();
    final labels = <String, String>{};
    final results = <Json>[];
    for (final p in people) {
      if (p['userId'] == widget.viewer?['id']) continue;
      final skills = <String>{};
      for (final skill in tags(p)) {
        final name = skill.trim();
        if (name.isEmpty) continue;
        final key = name.toLowerCase();
        labels.putIfAbsent(key, () => name);
        skills.add(key);
      }
      if (!skills.containsAll(selected)) continue;
      final text = [fullName(p), str(p['experience']), ...skills].join(' ');
      if (text.toLowerCase().contains(query)) results.add(p);
    }
    final options = {...labels.keys, ...selected}.toList()..sort();
    final count = results.length;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: pad,
      children: [
        heading('Developers'),
        TextFormField(
          controller: search,
          decoration: const InputDecoration(
            hintText: 'Search by name, role or skill',
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (options.isNotEmpty)
              OutlinedButton.icon(
                onPressed: () => setState(() => showSkills = !showSkills),
                icon: Icon(showSkills ? Icons.expand_less : Icons.tune),
                label: Text(
                  selected.isEmpty ? 'Skills' : 'Skills (${selected.length})',
                ),
              ),
            Text(count == 1 ? '1 result' : '$count results'),
            if (selected.isNotEmpty || search.text.isNotEmpty)
              TextButton(
                onPressed: () => setState(() {
                  selected.clear();
                  search.clear();
                }),
                child: const Text('Reset'),
              ),
          ],
        ),
        if (showSkills && options.isNotEmpty)
          const Text(
            'Match all selected skills',
            style: TextStyle(color: muted),
          ),
        if (showSkills || selected.isNotEmpty)
          Wrap(
            spacing: 6,
            children: [
              for (final key in showSkills ? options : selected)
                FilterChip(
                  label: Text(labels[key] ?? key),
                  selected: selected.contains(key),
                  selectedColor: butter,
                  onSelected: (value) => setState(() {
                    if (value) {
                      selected.add(key);
                    } else {
                      selected.remove(key);
                    }
                  }),
                ),
            ],
          ),
        gap,
        if (results.isEmpty)
          Text(
            people.isEmpty
                ? 'No developers found.'
                : 'No matches. Try fewer skills or reset your search.',
          ),
        for (final p in results)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: card,
              borderRadius: radius,
              child: InkWell(
                borderRadius: radius,
                onTap: () => openDeveloperProfile(
                  context,
                  widget.api,
                  p['id'],
                  viewer: widget.viewer,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          avatar(fullName(p), photo: p['photo']),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  fullName(p),
                                  style: titleStyle.copyWith(fontSize: 19),
                                ),
                                Text(
                                  str(p['experience']).isEmpty
                                      ? 'Developer'
                                      : p['experience'],
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                      if (str(p['biography']).isNotEmpty) ...[
                        gap,
                        Text(
                          p['biography'],
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      if (tags(p).isNotEmpty) ...[gap, chips(tags(p).take(5))],
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  });
}

class ProfileEditor extends StatefulWidget {
  final Api api;
  final Json user;
  final Json? profile;
  final Json? suggested;
  final String? initialField;
  const ProfileEditor(
    this.api,
    this.user,
    this.profile, {
    this.suggested,
    this.initialField,
    super.key,
  });
  @override
  State<ProfileEditor> createState() => _EditorState();
}

class _EditorState extends State<ProfileEditor> {
  late final Json draft = {...?widget.profile, ...?widget.suggested};
  late final Json work = {...?draft['workExperience'] as Json?};
  late bool employed = work.isNotEmpty;
  bool busy = false;
  Future<void> photo() async {
    setState(() => busy = true);
    try {
      final image = await choosePhoto();
      if (mounted && image != null) setState(() => draft['photo'] = image);
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save() async {
    final body = <String, dynamic>{
      for (final k in textFields.keys) k: str(draft[k]),
      for (final k in groups.keys) k: draft[k] ?? <String>[],
      'workExperience': employed ? work : null,
      'photo': draft['photo'],
    };
    final error = profileProblem(body);
    if (error != null) {
      notice(context, error);
      return;
    }
    setState(() => busy = true);
    try {
      await widget.api.request(
        '/profiles/me',
        method: widget.profile == null ? 'POST' : 'PUT',
        data: body,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget field(
    String key,
    String label, {
    Json? target,
    int limit = 255,
    bool multiple = false,
  }) {
    final record = target ?? draft;
    final items = groups.containsKey(key);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        key: ValueKey(key),
        autofocus: key == widget.initialField,
        initialValue: items
            ? (record[key] as List?)?.join(', ')
            : str(record[key]),
        maxLength: items ? null : limit,
        minLines: multiple ? 3 : 1,
        maxLines: multiple || items ? 6 : 1,
        decoration: InputDecoration(labelText: label, counterText: ''),
        onChanged: (value) => record[key] = items ? words(value) : value.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.suggested != null
            ? 'Review import'
            : widget.profile == null
            ? 'Create profile'
            : 'Edit profile',
      ),
    ),
    body: SafeArea(
      child: AbsorbPointer(
        absorbing: busy,
        child: SingleChildScrollView(
          padding: pad,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.suggested != null) ...[
                panel([
                  const Text(
                    'Review the suggestions before saving. Your existing text has been kept.',
                  ),
                ], color: butter),
                gap,
              ],
              Center(
                child: avatar(
                  fullName(widget.user),
                  photo: draft['photo'],
                  size: 84,
                ),
              ),
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  TextButton.icon(
                    onPressed: photo,
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: const Text('Choose photo'),
                  ),
                  if (str(draft['photo']).isNotEmpty)
                    TextButton(
                      onPressed: () => setState(() => draft['photo'] = ''),
                      child: const Text('Remove'),
                    ),
                ],
              ),
              gap,
              for (final e in textFields.entries)
                field(
                  e.key,
                  e.value,
                  limit: e.key == 'biography' ? 2000 : 255,
                  multiple: ['biography', 'education'].contains(e.key),
                ),
              heading('Technical skills'),
              const Text('Separate items with commas.'),
              gap,
              for (final e in groups.entries) field(e.key, e.value),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('I have work experience'),
                value: employed,
                onChanged: (v) => setState(() => employed = v!),
              ),
              if (employed) ...[
                field('company', 'Company', target: work, limit: 150),
                field('role', 'Role', target: work, limit: 150),
                field(
                  'duties',
                  'Description (optional)',
                  target: work,
                  limit: 2000,
                  multiple: true,
                ),
              ],
              gap,
              FilledButton(
                onPressed: busy ? null : save,
                child: Text(busy ? 'Please wait…' : 'Save profile'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
