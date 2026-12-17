import 'package:flutter/material.dart';
import 'api.dart';
import 'ui.dart';
import 'reclamations.dart';

class RecruiterHome extends StatefulWidget {
  final Api api;
  final VoidCallback? onSignOut;
  const RecruiterHome(this.api, this.onSignOut, {super.key});
  @override
  State<RecruiterHome> createState() => _RecruiterHomeState();
}

class _RecruiterHomeState extends State<RecruiterHome> {
  static const labels = {
    'firstName': 'First name',
    'lastName': 'Last name',
    'phone': 'Phone',
    'companyName': 'Company name',
    'domain': 'Domain',
    'location': 'Location',
    'website': 'Website (https://...)',
    'description': 'Description',
  };
  final fields = {for (final k in labels.keys) k: TextEditingController()};
  bool loaded = false, busy = false;
  String error = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> load() async {
    setState(() => error = '');
    try {
      final p = await widget.api.request('/recruiter/profile') as Json;
      if (!mounted) return;
      for (final k in labels.keys) {
        fields[k]!.text = str(p[k]);
      }
      setState(() => loaded = true);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  Future<void> save() async {
    setState(() => busy = true);
    try {
      await widget.api.request(
        '/recruiter/profile',
        method: 'PUT',
        data: {for (final k in labels.keys) k: fields[k]!.text.trim()},
      );
      if (mounted) notice(context, 'Profile saved.');
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Company profile'),
      actions: [
        IconButton(
          tooltip: 'Send a complaint',
          icon: const Icon(Icons.report_outlined),
          onPressed: () => open(context, SendReclamation(widget.api)),
        ),
        IconButton(
          tooltip: 'Sign out',
          icon: const Icon(Icons.logout),
          onPressed: widget.onSignOut,
        ),
      ],
    ),
    body: !loaded
        ? Center(
            child: error.isEmpty
                ? const CircularProgressIndicator()
                : TextButton(onPressed: load, child: Text('$error Try again')),
          )
        : ListView(
            padding: pad,
            children: [
              for (final k in labels.keys) ...[
                TextField(
                  controller: fields[k],
                  maxLines: k == 'description' ? 4 : 1,
                  decoration: InputDecoration(labelText: labels[k]),
                ),
                gap,
              ],
              FilledButton(
                onPressed: busy ? null : save,
                child: const Text('Save profile'),
              ),
            ],
          ),
  );
}