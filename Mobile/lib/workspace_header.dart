import 'package:flutter/material.dart';

import 'api.dart';
import 'notifications.dart';
import 'reclamations.dart';
import 'ui.dart';
import 'visitor.dart';

AppBar workspaceHeader(
  BuildContext context,
  Api api,
  Json user,
  VoidCallback? onSignOut,
  ValueChanged<int> go,
) {
  final compact = MediaQuery.sizeOf(context).width < 610;

  Future<void> showNotifications() async {
    final recruiter = user['role'] == 'RECRUITER';
    final target = await open<NotificationTarget>(
      context,
      NotificationsScreen(api, recruiter: recruiter),
    );
    if (!context.mounted || target == null) return;
    go(target == NotificationTarget.inbox ? 3 : 2);
  }

  Widget action(IconData icon, String label, VoidCallback? onPressed) {
    if (!compact) {
      return TextButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(label),
      );
    }
    return TextButton(
      onPressed: onPressed,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 19),
            Text(label, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }

  return AppBar(
    titleSpacing: 8,
    title: FittedBox(
      fit: BoxFit.scaleDown,
      child: TextButton(
        onPressed: () =>
            open<void>(context, VisitorScreen.signedIn(api: api, user: user)),
        child: const Logo(),
      ),
    ),
    actions: [
      IconButton(
        tooltip: 'Notifications',
        onPressed: showNotifications,
        icon: const Icon(Icons.notifications_outlined),
      ),
      action(
        Icons.report_outlined,
        compact ? 'Complaint' : 'Send a complaint',
        () => open<void>(context, SendReclamation(api)),
      ),
      action(Icons.logout, 'Sign out', onSignOut),
    ],
  );
}
