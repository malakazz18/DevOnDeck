import 'package:flutter/material.dart';
import 'api.dart';
import 'signup.dart';
import 'ui.dart';
import 'profiles.dart';
import 'cv.dart';
import 'messages.dart';
<<<<<<< Updated upstream
=======
import 'jobs.dart';
import 'recruiter_workspace.dart';
import 'reclamations.dart';
>>>>>>> Stashed changes

void main() => runApp(const DevOnDeck());

class DevOnDeck extends StatefulWidget {
  const DevOnDeck({super.key, this.session});

  /// The authentication flow can supply an existing developer session.
  final ({Api api, Json user})? session;

  @override
  State<DevOnDeck> createState() => _DevOnDeckState();
}

class _DevOnDeckState extends State<DevOnDeck> {
  final navigator = GlobalKey<NavigatorState>();
  late Api api;
  Json? user;
  bool leaving = false;
  @override
  void initState() {
    super.initState();
    api = widget.session?.api ?? Api();
    user = widget.session?.user;
    if (user != null) api.onExpired = reset;
  }

  void reset() {
    if (!mounted) return;
    navigator.currentState?.popUntil((r) => r.isFirst);
    api.close();
    setState(() {
      user = null;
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
        // GitHub is not supported by SignupRequest yet.
      } else
        'companyName': values['companyName'],
    };
    await api.request(
      developer ? '/auth/register/developer' : '/auth/register/recruiter',
      method: 'POST',
      data: data,
    );
  }

  Future<void> logout() async {
    if (leaving) return;
    final current = api;
    setState(() => leaving = true);
    try {
      await current.request('/auth/logout', method: 'POST');
      if (mounted && current == api) reset();
    } catch (e) {
      if (!mounted || current != api) return;
      setState(() => leaving = false);
      notice(navigator.currentContext!, e);
    }
  }

  @override
  void dispose() {
    api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'DevOnDeck',
    theme: appTheme,
    navigatorKey: navigator,
    home: user == null
<<<<<<< Updated upstream
        ? SignUp(onRegister: register)
        : DeveloperWorkspace(
            api: api,
            user: user!,
            onSignOut: leaving ? null : logout,
=======
        ? SignIn(api, (u) => setState(() => user = u))
               : switch (user!['role']) {
'RECRUITER' => RecruiterHome(api, user!, leaving ? null : logout),            'ADMIN' => AdminReclamations(api, leaving ? null : logout),
            _ => DeveloperWorkspace(
              api: api,
              user: user!,
              onSignOut: leaving ? null : logout,
            ),
          },
  );
}

class SignIn extends StatefulWidget {
  final Api api;
  final ValueChanged<Json> onLogin;
  const SignIn(this.api, this.onLogin, {super.key});
  @override
  State<SignIn> createState() => _SignInState();
}

class _SignInState extends State<SignIn> {
  final email = TextEditingController(), password = TextEditingController();
  String error = '';
  bool busy = false, hidden = true;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy) return;
    if (email.text.trim().isEmpty || password.text.isEmpty) {
      setState(() => error = 'Enter your email and password.');
      return;
    }
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final user =
          await widget.api.request(
                '/auth/signin',
                method: 'POST',
                data: {'email': email.text.trim(), 'password': password.text},
              )
              as Json;
      if (mounted) widget.onLogin(user);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: sky,
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: pad,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: panel([
              const FittedBox(fit: BoxFit.scaleDown, child: Logo()),
              const SizedBox(height: 38),
              Text('Welcome back.', style: titleStyle.copyWith(fontSize: 34)),
              const Text('Sign in to your developer workspace.'),
              const SizedBox(height: 24),
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.mail_outline),
                ),
              ),
              gap,
              TextField(
                controller: password,
                obscureText: hidden,
                autocorrect: false,
                enableSuggestions: false,
                onSubmitted: (_) => submit(),
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    tooltip: hidden ? 'Show password' : 'Hide password',
                    onPressed: () => setState(() => hidden = !hidden),
                    icon: Icon(
                      hidden
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
              ),
              if (error.isNotEmpty) ...[
                gap,
                Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              gap,
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: busy ? null : submit,
                  child: Text(busy ? 'Signing in…' : 'Sign in'),
                ),
              ),
            ], color: paper),
>>>>>>> Stashed changes
          ),
  );
}

/// Can be mounted directly by the team's router with a signed-in Api.
class DeveloperWorkspace extends StatefulWidget {
  final Api api;
  final Json user;
  final VoidCallback? onSignOut;
  const DeveloperWorkspace({
    required this.api,
    required this.user,
    required this.onSignOut,
    super.key,
  });
  @override
  State<DeveloperWorkspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<DeveloperWorkspace> {
  int page = 0;
  void go(int index) => setState(() => page = index);
  @override
  Widget build(BuildContext context) {
    final api = widget.api, user = widget.user;
    return Scaffold(
      appBar: AppBar(
        title: const FittedBox(child: Logo()),
        actions: [
          TextButton.icon(
            onPressed: widget.onSignOut,
            icon: const Icon(Icons.logout, size: 18),
            label: const Text('Sign out'),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: switch (page) {
              1 => Directory(api),
              2 => Messages(api, user),
              3 => CvScreen(api, user),
              4 => MyProfile(api, user),
              _ => Overview(api, user, go),
            },
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: page,
        onDestinationSelected: go,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            label: 'People',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            label: 'Inbox',
          ),
          NavigationDestination(
            icon: Icon(Icons.description_outlined),
            label: 'My CV',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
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
  const Overview(this.api, this.user, this.go, {super.key});
  @override
  Widget build(BuildContext context) => Loaded(
    () => Future.wait([
      api.profile(),
      api.request('/workspace'),
      api.list('/messages/contacts'),
    ]),
    (data, refresh) {
      final p = data[0] as Json?;
      final stats = data[1] as Json;
      final activity = (stats['entries'] as List).cast<Json>();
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
      final completed = steps.values.where((done) => done).length;
      final score = completed * 100 ~/ steps.length;
      Future<void> complete(String field) async {
        final saved = await open<bool>(
          context,
          ProfileEditor(api, user, p, initialField: field),
        );
        if (saved == true) await refresh();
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
                avatar(fullName(user), photo: p?['photo'], size: 54),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    fullName(user),
                    style: titleStyle.copyWith(color: paper, fontSize: 21),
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
              title: Text('Profile checklist ($completed/${steps.length})'),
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
                      semanticLabel: step.value ? 'Complete' : 'Add',
                    ),
                    title: Text(
                      step.key == 'featuredLanguages'
                          ? 'Skills'
                          : textFields[step.key]!,
                      style: const TextStyle(color: paper),
                    ),
                    trailing: step.value
                        ? null
                        : const Icon(Icons.chevron_right, color: butter),
                    onTap: step.value ? null : () => complete(step.key),
                  ),
              ],
            ),
            Wrap(
              spacing: 8,
              children: [
                FilledButton(
                  onPressed: () => go(4),
                  style: FilledButton.styleFrom(
                    backgroundColor: butter,
                    foregroundColor: ink,
                  ),
                  child: const Text('My profile'),
                ),
                TextButton(
                  onPressed: () => go(3),
                  child: const Text(
                    'Manage CV →',
                    style: TextStyle(color: paper),
                  ),
                ),
              ],
            ),
          ], color: ink),
          gap,
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final item in {
                'Profile views': stats['profileViews'],
                'Matching jobs': activity
                    .where((a) => a['kind'] == 'MATCHING_JOB')
                    .length,
                'Applications': activity
                    .where((a) => a['kind'] == 'APPLICATION')
                    .length,
                'Interviews': activity
                    .where((a) => a['kind'] == 'INTERVIEW')
                    .length,
              }.entries)
                FractionallySizedBox(
                  widthFactor: .48,
                  child: panel([
                    Text('${item.value}', style: titleStyle),
                    Text(item.key),
                  ], color: item.key == 'Profile views' ? sky : card),
                ),
            ],
          ),
          heading('Recent messages'),
          if (recent.isEmpty)
            panel([
              const Text('No messages yet.'),
              TextButton(
                onPressed: () => go(2),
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
                await open(context, Thread(api, user, c));
                await refresh();
              },
            ),
          heading('Activity'),
          if (activity.isEmpty)
            panel([const Text('Your latest updates will appear here.')]),
          for (final a in activity)
            ListTile(
              title: Text(str(a['title'])),
              subtitle: Text(str(a['detail'])),
            ),
        ],
      );
    },
  );
}
