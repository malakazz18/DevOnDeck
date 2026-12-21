
import 'package:flutter/material.dart';

import 'api.dart';
import 'signin.dart';
import 'signup.dart';
import 'visitor.dart';
import 'organizations.dart';
import 'ui.dart';
import 'profiles.dart';
import 'cv.dart';
import 'job_matching.dart';
import 'jobs.dart';
import 'messages.dart';
import 'notifications.dart';
import 'recruiter_workspace.dart';
import 'workspace_header.dart';
import 'reclamations.dart';

void main() => runApp(const DevOnDeck());

class DevOnDeck extends StatefulWidget {
  const DevOnDeck({super.key, this.session});

  final ({Api api, Json user})? session;

  @override
  State<DevOnDeck> createState() => _DevOnDeckState();
}

class _DevOnDeckState extends State<DevOnDeck> {
  final navigator = GlobalKey<NavigatorState>();

  late Api api;
  Json? user;
  Json? pendingApplication;
  bool leaving = false;
  bool confirmingLogout = false;

  @override
  void initState() {
    super.initState();

    api = widget.session?.api ?? Api();
    user = widget.session?.user;

    if (user != null) {
      api.onExpired = reset;
    }
  }

  void reset() {
    if (!mounted) return;

    navigator.currentState?.popUntil((r) => r.isFirst);
    api.close();

    setState(() {
      user = null;
      pendingApplication = null;
      leaving = false;
      api = Api();
    });
  }

  Future<void> register(Json values) async {
    final developer = values['role'] == 'DEVELOPER';

    final data = <String, dynamic>{
      'email': values['email'],
      'password': values['password'],
      'phone': values['phone'],
      if (developer) ...{
        'firstName': values['firstName'],
        'lastName': values['lastName'],
        'skills': (values['skills'] as List).join(', '),
        'portfolio': values['portfolio'],
      } else
        'companyName': values['companyName'],
    };

    await api.request(
      developer
          ? '/auth/register/developer'
          : '/auth/register/recruiter',
      method: 'POST',
      data: data,
    );
  }

  Future<void> logout() async {
    if (leaving || confirmingLogout) return;

    confirmingLogout = true;
    final confirmed = await showDialog<bool>(
      context: navigator.currentContext!,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    confirmingLogout = false;
    if (!mounted || confirmed != true) return;

    final current = api;

    setState(() => leaving = true);

    try {
      await current.request('/auth/logout', method: 'POST');

      if (mounted && current == api) {
        reset();
      }
    } catch (e) {
      if (!mounted || current != api) return;

      setState(() => leaving = false);

      notice(navigator.currentContext!, e);
    }
  }

  Future<void> openSignUp({bool? developer, bool fromSignIn = false}) async {
    final signIn = await navigator.currentState!.push<bool>(
      MaterialPageRoute(
        builder: (_) => developer == null
            ? SignUp(onRegister: register)
            : SignUpForm(developer: developer, onRegister: register),
      ),
    );
    if (mounted && signIn == true && !fromSignIn) openSignIn();
  }

  void openSignIn() {
    navigator.currentState!.push(
      MaterialPageRoute(
        builder: (_) => SignIn(
          api,
          (u) {
            setState(() {
              user = u;
            });

            api.onExpired = reset;

            navigator.currentState!.pop();
          },
          onSignUp: () => openSignUp(fromSignIn: true),
        ),
      ),
    );
  }

  @override
  void dispose() {
    api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'DevOnDeck',
      theme: appTheme,
      navigatorKey: navigator,
      home: user == null
          ? VisitorScreen(
              api: api,
              onSignIn: openSignIn,
              onSignUp: openSignUp,
              onApply: (job) {
                setState(() {
                  pendingApplication = Map<String, dynamic>.from(job);
                });
                openSignIn();
              },
            )
          : switch (user!['role']) {
              'RECRUITER' => RecruiterHome(
                  api,
                  user!,
                  leaving ? null : logout,
                ),
              'ADMIN' => AdminReclamations(
                  api,
                  leaving ? null : logout,
                ),
              _ => DeveloperWorkspace(
                  api: api,
                  user: user!,
                  onSignOut: leaving ? null : logout,
                  pendingApplication: user!['role'] == 'DEVELOPER'
                      ? pendingApplication
                      : null,
                  onPendingApplicationHandled: () {
                    if (mounted) setState(() => pendingApplication = null);
                  },
                ),
            },
    );
  }
}

class DeveloperWorkspace extends StatefulWidget {
  final Api api;
  final Json user;
  final VoidCallback? onSignOut;
  final Json? pendingApplication;
  final VoidCallback? onPendingApplicationHandled;

  const DeveloperWorkspace({
    required this.api,
    required this.user,
    required this.onSignOut,
    this.pendingApplication,
    this.onPendingApplicationHandled,
    super.key,
  });

  @override
  State<DeveloperWorkspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<DeveloperWorkspace> {
  int page = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final job = widget.pendingApplication;
      if (!mounted || job == null) return;
      widget.onPendingApplicationHandled?.call();
      applyForJob(context, widget.api, job, isOffer: job['source'] != 'job');
    });
  }

  void go(int index) {
    setState(() => page = index);
  }

  @override
  Widget build(BuildContext context) {
    final api = widget.api;
    final user = widget.user;

    return Scaffold(
      appBar: workspaceHeader(context, api, user, widget.onSignOut, go),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: switch (page) {
              1 => Directory(api, viewer: user),
              2 => Organizations(api),
              3 => Messages(api, user),
              4 => CvScreen(api, user),
              5 => MyProfile(api, user),
              _ => Overview(api, user, go),
            },
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: page,
        onDestinationSelected: go,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'People',
          ),
          NavigationDestination(
            icon: Icon(Icons.business_outlined),
            selectedIcon: Icon(Icons.business),
            label: 'Organizations',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble),
            label: 'Inbox',
          ),
          NavigationDestination(
            icon: Icon(Icons.description_outlined),
            selectedIcon: Icon(Icons.description),
            label: 'My CV',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class Overview extends StatelessWidget {
  final Api api;
  final Json user;
  final ValueChanged<int> go;

  const Overview(
    this.api,
    this.user,
    this.go, {
    super.key,
  });

  Future<List<Json>?> _applications() async {
    try {
      return await api.list('/applications/mine');
    } on ApiError {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Loaded(
      () async {
        final data = await Future.wait([
          api.profile(),
          api.request('/workspace'),
          api.list('/messages/contacts'),
          _applications(),
        ]);
        return (data: data, matches: loadJobMatches(api, data[0] as Json?));
      },
      (result, refresh) {
        final data = result.data;
        final p = data[0] as Json?;
        final stats = data[1] as Json;
        final applications = data[3] as List<Json>?;
        final activity = (stats['entries'] as List).cast<Json>();

        Widget activityTile(Json item) {
          final target = item['kind'] == 'NOTIFICATION'
              ? notificationTarget(str(item['link']), recruiter: false)
              : null;
          return ListTile(
            title: Text(str(item['title'])),
            subtitle: Text(str(item['detail'])),
            trailing: target == null ? null : const Icon(Icons.chevron_right),
            onTap: target == NotificationTarget.inbox ? () => go(3) : null,
          );
        }

        final recent = (data[2] as List<Json>)
            .where((c) => str(c['preview']).isNotEmpty)
            .take(3);

        final steps = {
          'biography': str(p?['biography']).isNotEmpty,
          'featuredLanguages':
              p != null && tags(p).any((s) => s.trim().isNotEmpty),
          'education': str(p?['education']).isNotEmpty,
          'portfolio': str(p?['portfolio']).isNotEmpty,
          'experience':
              str(p?['experience']).isNotEmpty ||
              str(p?['workExperience']?['role']).isNotEmpty,
        };

        final completed =
            steps.values.where((done) => done).length;

        final score = completed * 100 ~/ steps.length;

        Future<void> complete(String field) async {
          final saved = await open<bool>(
            context,
            ProfileEditor(
              api,
              user,
              p,
              initialField: field,
            ),
          );

          if (saved == true) {
            await refresh();
          }
        }

        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: pad,
          children: [
            Text(
              'Hello, ${user['firstName'] ?? 'developer'}.',
              style: titleStyle.copyWith(fontSize: 34),
            ),

            gap,

            panel([
              Row(
                children: [
                  avatar(
                    fullName(user),
                    photo: p?['photo'],
                    size: 54,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      fullName(user),
                      style: titleStyle.copyWith(
                        color: paper,
                        fontSize: 21,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              Text(
                'Profile completion   $score%',
                style: const TextStyle(color: paper),
              ),

              const SizedBox(height: 8),

              LinearProgressIndicator(
                value: score / 100,
                color: butter,
                backgroundColor: Colors.white24,
                borderRadius: radius,
                minHeight: 7,
              ),

              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                shape: const Border(),
                collapsedShape: const Border(),
                iconColor: butter,
                collapsedIconColor: butter,
                textColor: butter,
                collapsedTextColor: butter,
                title: Text(
                  'Profile checklist ($completed/${steps.length})',
                ),
                children: [
                  for (final step in steps.entries)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: Icon(
                        step.value
                            ? Icons.check_circle
                            : Icons.add_circle_outline,
                        color: step.value ? sky : butter,
                        semanticLabel:
                            step.value ? 'Complete' : 'Add',
                      ),
                      title: Text(
                        step.key == 'featuredLanguages'
                            ? 'Skills'
                            : textFields[step.key]!,
                        style: const TextStyle(color: paper),
                      ),
                      trailing: step.value
                          ? null
                          : const Icon(
                              Icons.chevron_right,
                              color: butter,
                            ),
                      onTap: step.value
                          ? null
                          : () => complete(step.key),
                    ),
                ],
              ),

              Wrap(
                spacing: 8,
                children: [
                  FilledButton(
                    onPressed: () => go(5),
                    style: FilledButton.styleFrom(
                      backgroundColor: butter,
                      foregroundColor: ink,
                    ),
                    child: const Text('My profile'),
                  ),
                  TextButton(
                    onPressed: () => go(4),
                    child: const Text(
                      'Manage CV →',
                      style: TextStyle(color: paper),
                    ),
                  ),
                ],
              ),
            ], color: ink),

            gap,

            FutureBuilder<MatchReport?>(
              future: result.matches,
              builder: (context, matches) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final item in {
                        'Profile views': stats['profileViews'],
                        'Matching jobs': matches.data?.jobs.length ?? '—',
                        'Applications': applications?.length ?? '—',
                        'Accepted': applications
                                ?.where((a) => a['status'] == 'ACCEPTED')
                                .length ??
                            '—',
                      }.entries)
                        FractionallySizedBox(
                          widthFactor: .48,
                          child: panel([
                            Text(
                              '${item.value}',
                              style: titleStyle,
                            ),
                            Text(item.key),
                          ], color: item.key == 'Profile views'
                              ? sky
                              : card),
                        ),
                    ],
                  ),
                  heading('Recommended jobs'),
                  RecommendedJobs(matches, api),
                ],
              ),
            ),

            heading('Recent messages'),

            if (recent.isEmpty)
              panel([
                const Text('No messages yet.'),
                TextButton(
                  onPressed: () => go(3),
                  child: const Text('Browse recruiters →'),
                ),
              ]),

            for (final c in recent)
              ListTile(
                leading: avatar(c['name']),
                title: Text(c['name']),
                subtitle: Text(
                  c['preview'],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () async {
                  await open(
                    context,
                    Thread(api, user, c),
                  );

                  await refresh();
                },
              ),

            heading('Activity'),

            if (activity.isEmpty)
              panel([
                const Text(
                  'Your latest updates will appear here.',
                ),
              ]),

            for (final item in activity) activityTile(item),
          ],
        );
      },
    );
  }
}
