import 'dart:async';
import 'package:flutter/material.dart';

import 'api.dart';
import 'ui.dart';

enum NotificationTarget { inbox, applications }

NotificationTarget? notificationTarget(String link, {required bool recruiter}) {
  final uri = Uri.tryParse(link.trim());
  if (uri == null || uri.hasScheme || uri.hasAuthority) return null;
  final prefix = recruiter ? '/recruiter-dashboard' : '/developer-dashboard';
  final path = uri.path.replaceFirst(RegExp(r'/+$'), '');
  if (path == '/messages' || path == '$prefix/messages') {
    return NotificationTarget.inbox;
  }
  if (recruiter &&
      (path == '/applications' || path == '$prefix/applications')) {
    return NotificationTarget.applications;
  }
  return null;
}

class NotificationsScreen extends StatefulWidget {
  final Api api;
  final bool recruiter;

  const NotificationsScreen(this.api, {required this.recruiter, super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsState();
}

class _NotificationsState extends State<NotificationsScreen> {
  Timer? timer;
  List<Json>? items;
  String? error;
  bool loading = false;

  @override
  void initState() {
    super.initState();
    refresh();
    timer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          ModalRoute.of(context)?.isCurrent == true) {
        refresh();
      }
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<List<Json>> load() async {
    if (widget.recruiter) return widget.api.list('/recruiter/notifications');
    final workspace = await widget.api.request('/workspace') as Json;
    return (workspace['entries'] as List)
        .cast<Json>()
        .where((item) => item['kind'] == 'NOTIFICATION')
        .toList();
  }

  Future<void> refresh() async {
    if (loading) return;
    loading = true;
    try {
      final next = await load();
      if (mounted) {
        setState(() {
          items = next;
          error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      loading = false;
    }
  }

  Widget notification(Json item) {
    final target = notificationTarget(
      str(item['link']),
      recruiter: widget.recruiter,
    );
    final date = DateTime.tryParse(str(item['createdAt']))?.toLocal();
    final local = MaterialLocalizations.of(context);
    final icon = switch (target) {
      NotificationTarget.inbox => Icons.chat_bubble_outline,
      NotificationTarget.applications => Icons.assignment_outlined,
      null => Icons.notifications_none,
    };
    return Card(
      elevation: 0,
      color: card,
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: sky,
          foregroundColor: ink,
          child: Icon(icon),
        ),
        title: Text(
          str(item['title']),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(str(item['detail'])),
            if (date != null) ...[
              const SizedBox(height: 6),
              Text(
                '${local.formatMediumDate(date)} · ${TimeOfDay.fromDateTime(date).format(context)}',
                style: const TextStyle(color: muted, fontSize: 12),
              ),
            ],
          ],
        ),
        trailing: target == null ? null : const Icon(Icons.chevron_right),
        onTap: target == null ? null : () => Navigator.pop(context, target),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Notifications')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: items == null && error == null
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: refresh,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: pad,
                    itemCount: 1 + (items?.length ?? 0),
                    itemBuilder: (_, index) {
                      if (index > 0) return notification(items![index - 1]);
                      if (error != null) {
                        return Column(
                          children: [
                            Text(error!),
                            OutlinedButton(
                              onPressed: refresh,
                              child: const Text('Try again'),
                            ),
                            gap,
                          ],
                        );
                      }
                      if (items!.isEmpty) {
                        return panel([const Text('No notifications yet.')]);
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ),
        ),
      ),
    ),
  );
}
