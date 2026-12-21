import 'dart:async';
import 'package:flutter/material.dart';
import 'api.dart';
import 'ui.dart';

class Messages extends StatelessWidget {
  final Api api;
  final Json user;
  const Messages(this.api, this.user, {super.key});
  @override
  Widget build(BuildContext context) => Mailbox(
    api,
    'contacts',
    (items, refresh) => ListView(
      padding: pad,
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        heading('Inbox'),
        Text(
          user['role'] == 'DEVELOPER'
              ? 'Choose a developer or recruiter to start a conversation.'
              : 'Choose a developer to start a conversation.',
        ),
        gap,
        if (items.isEmpty)
          Text(
            user['role'] == 'DEVELOPER'
                ? 'No developers or recruiters available yet.'
                : 'No developers available yet.',
          ),
        for (final contact in items)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: avatar(contact['name']),
            title: Text(
              contact['name'],
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              contact['preview'] ?? 'Start a conversation',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              await open(context, Thread(api, user, contact));
              await refresh();
            },
          ),
      ],
    ),
  );
}

class Thread extends StatefulWidget {
  final Api api;
  final Json user, contact;
  const Thread(this.api, this.user, this.contact, {super.key});
  @override
  State<Thread> createState() => _ThreadState();
}

class _ThreadState extends State<Thread> {
  final draft = TextEditingController();
  final scroll = ScrollController();
  bool sending = false;
  String get peer => widget.contact['id'].toString();
  @override
  void dispose() {
    draft.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> send(Future<void> Function() refresh) async {
    final content = draft.text.trim();
    if (content.isEmpty || sending) return;
    setState(() => sending = true);
    try {
      await widget.api.request(
        '/messages/$peer',
        method: 'POST',
        data: {'content': content},
      );
      if (!mounted) return;
      draft.clear();
      await refresh();
      if (mounted && scroll.hasClients) scroll.jumpTo(0);
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  String timestamp(Json message) {
    final date = DateTime.tryParse(str(message['sentAt']))?.toLocal();
    if (date == null) return '';
    final local = MaterialLocalizations.of(context);
    return '${local.formatShortDate(date)} · ${TimeOfDay.fromDateTime(date).format(context)}';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.contact['name'], style: const TextStyle(fontSize: 18)),
    ),
    body: SafeArea(
      child: Mailbox(
        widget.api,
        peer,
        (items, refresh) => Column(
          children: [
            Expanded(
              child: items.isEmpty
                  ? const Center(child: Text('Send the first message.'))
                  : ListView.builder(
                      padding: pad,
                      controller: scroll,
                      reverse: true,
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final message = items[items.length - 1 - index];
                        final mine = message['senderId'] == widget.user['id'];
                        return Align(
                          alignment: mine
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            constraints: BoxConstraints(
                              maxWidth: MediaQuery.sizeOf(context).width * .78,
                            ),
                            decoration: BoxDecoration(
                              color: mine ? ink : sky,
                              borderRadius: radius,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  message['content'],
                                  style: TextStyle(
                                    color: mine ? paper : ink,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  timestamp(message),
                                  style: TextStyle(
                                    color: mine ? butter : ink,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: draft,
                      readOnly: sending,
                      maxLines: 4,
                      minLines: 1,
                      maxLength: 2000,
                      decoration: const InputDecoration(
                        hintText: 'Message',
                        counterText: '',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Send message',
                    onPressed: sending ? null : () => send(refresh),
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class Mailbox extends StatefulWidget {
  final Api api;
  final String path;
  final Widget Function(List<Json>, Future<void> Function()) builder;
  const Mailbox(this.api, this.path, this.builder, {super.key});
  @override
  State<Mailbox> createState() => _MailboxState();
}

class _MailboxState extends State<Mailbox> {
  List<Json>? items;
  String? error;
  Timer? timer;
  int revision = 0;
  @override
  void initState() {
    super.initState();
    refresh();
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> refresh() async {
    if (!mounted) return;
    timer?.cancel();
    final current = ++revision;
    try {
      final data = await widget.api.list('/messages/${widget.path}');
      if (mounted && current == revision) {
        setState(() {
          items = data;
          error = null;
        });
      }
    } catch (e) {
      if (mounted && current == revision) setState(() => error = e.toString());
    } finally {
      if (mounted && current == revision) scheduleCheck();
    }
  }

  void scheduleCheck() {
    timer = Timer(const Duration(seconds: 4), () {
      if (!mounted) return;
      if (ModalRoute.of(context)?.isCurrent == true &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        refresh();
      } else {
        scheduleCheck();
      }
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (error != null)
        TextButton(onPressed: refresh, child: Text('$error Retry')),
      Expanded(
        child: items == null
            ? (error == null
                  ? const Center(child: CircularProgressIndicator())
                  : const SizedBox())
            : widget.builder(items!, refresh),
      ),
    ],
  );
}
