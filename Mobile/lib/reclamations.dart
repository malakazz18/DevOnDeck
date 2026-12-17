import 'package:flutter/material.dart';
import 'api.dart';
import 'ui.dart';

const statuses = ['EN_ATTENTE', 'EN_COURS', 'RESOLUE'];

class SendReclamation extends StatefulWidget {
  final Api api;
  const SendReclamation(this.api, {super.key});
  @override
  State<SendReclamation> createState() => _SendState();
}

class _SendState extends State<SendReclamation> {
  final subject = TextEditingController(), message = TextEditingController();
  bool busy = false;

  @override
  void dispose() {
    subject.dispose();
    message.dispose();
    super.dispose();
  }

  Future<void> send() async {
    if (subject.text.trim().isEmpty || message.text.trim().isEmpty) {
      notice(context, 'Enter a subject and a message.');
      return;
    }
    setState(() => busy = true);
    try {
      await widget.api.request(
        '/reclamations',
        method: 'POST',
        data: {'subject': subject.text.trim(), 'message': message.text.trim()},
      );
      if (!mounted) return;
      notice(context, 'Complaint sent.');
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      notice(context, e);
      setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Send a complaint')),
    body: ListView(
      padding: pad,
      children: [
        TextField(
          controller: subject,
          maxLength: 255,
          decoration: const InputDecoration(labelText: 'Subject'),
        ),
        gap,
        TextField(
          controller: message,
          maxLength: 3000,
          maxLines: 6,
          decoration: const InputDecoration(labelText: 'Message'),
        ),
        gap,
        FilledButton(
          onPressed: busy ? null : send,
          child: const Text('Send'),
        ),
      ],
    ),
  );
}

class AdminReclamations extends StatelessWidget {
  final Api api;
  final VoidCallback? onSignOut;
  const AdminReclamations(this.api, this.onSignOut, {super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Complaints'),
      actions: [
        IconButton(
          tooltip: 'Sign out',
          icon: const Icon(Icons.logout),
          onPressed: onSignOut,
        ),
      ],
    ),
    body: Loaded(
      () => api.list('/admin/reclamations'),
      (items, refresh) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: pad,
        children: [
          if (items.isEmpty) const Text('No complaints.'),
          for (final r in items) ...[
            panel([
              Text(str(r['subject']), style: titleStyle),
              Text('${str(r['authorName'])}, ${str(r['authorEmail'])}'),
              gap,
              Text(str(r['message'])),
              gap,
              DropdownButton<String>(
                value: str(r['status']),
                items: [
                  for (final s in statuses)
                    DropdownMenuItem(value: s, child: Text(s)),
                ],
                onChanged: (s) async {
                  try {
                    await api.request(
                      '/admin/reclamations/${r['id']}/status',
                      method: 'PUT',
                      data: {'status': s},
                    );
                    await refresh();
                  } catch (e) {
                    if (context.mounted) notice(context, e);
                  }
                },
              ),
            ]),
            gap,
          ],
        ],
      ),
    ),
  );
}