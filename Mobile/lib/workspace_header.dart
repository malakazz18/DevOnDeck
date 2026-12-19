import 'package:flutter/material.dart';

import 'api.dart';
import 'reclamations.dart';
import 'ui.dart';
import 'visitor.dart';

AppBar workspaceHeader(
  BuildContext context,
  Api api,
  Json user,
  VoidCallback? onSignOut,
) {
  final compact = MediaQuery.sizeOf(context).width < 540;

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
      action(
        Icons.report_outlined,
        compact ? 'Complaint' : 'Send a complaint',
        () => open<void>(context, SendReclamation(api)),
      ),
      action(Icons.logout, 'Sign out', onSignOut),
    ],
  );
}
