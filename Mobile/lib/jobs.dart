
import 'package:flutter/material.dart';
import 'api.dart';
import 'ui.dart';

class JobsScreen extends StatelessWidget {
  final Api api;
  const JobsScreen(this.api, {super.key});
   Future<void> apply(BuildContext context, Json job) async {
    final letter = TextEditingController();
    final send = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(str(job['title'])),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(str(job['description'])),
              gap,
               TextField(
                controller: letter,
                maxLength: 3000,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Cover letter'),
                       
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
     if (send != true) return;
    try {
      await api.request(
        '/applications',
        method: 'POST',
        data: {'jobId': job['id'], 'coverLetter': letter.text.trim()},
      );
       if (context.mounted) notice(context, 'Application sent.');
    } on ApiError catch (e) {
      if (!context.mounted) return;
      notice(context, switch (e.status) {
        400 => 'Add your CV in "My CV" before applying.',
        409 => 'You already applied to this job.',
        _ => e.message,
      });
    }
  }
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
                await apply(context, job);
                await refresh();
              },
            ),
        ],
      ),
    ),
  );
}