import 'package:flutter/material.dart';
import 'api.dart';
import 'ui.dart';
import 'messages.dart';
import 'profiles.dart';
import 'reclamations.dart';
import 'recruiter.dart';

/// Recruiter app: Home, Offers, Applications, Inbox, Profile
/// (same sections as the website's organization workspace).
class RecruiterHome extends StatefulWidget {
  final Api api;
  final Json user;
  final VoidCallback? onSignOut;
  const RecruiterHome(this.api, this.user, this.onSignOut, {super.key});
  @override
  State<RecruiterHome> createState() => _RecruiterHomeState();
}

class _RecruiterHomeState extends State<RecruiterHome> {
  int page = 0;
  void go(int i) => setState(() => page = i);

  @override
  Widget build(BuildContext context) {
    final api = widget.api;
    return Scaffold(
      appBar: AppBar(
        title: const FittedBox(child: Logo()),
        actions: [
          IconButton(
            tooltip: 'Send a complaint',
            icon: const Icon(Icons.report_outlined),
            onPressed: () => open(context, SendReclamation(api)),
          ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: widget.onSignOut,
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: switch (page) {
              1 => OffersScreen(api),
              2 => ApplicationsScreen(api),
              3 => Messages(api, widget.user),
              4 => CompanyProfile(api),
              _ => RecruiterOverview(api, go),
            },
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: page,
        onDestinationSelected: go,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.work_outline), label: 'Offers'),
          NavigationDestination(icon: Icon(Icons.assignment_outlined), label: 'Applicants'),
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline), label: 'Inbox'),
          NavigationDestination(icon: Icon(Icons.business_outlined), label: 'Profile'),
        ],
      ),
    );
  }
}

// ---------- Shared small widgets ----------
Widget _box(List<Widget> children, {Color? color}) => Container(
  width: double.infinity,
  padding: const EdgeInsets.all(18),
  decoration: BoxDecoration(
    color: color ?? card,
    borderRadius: BorderRadius.circular(14),
    border: color == null ? Border.all(color: ink.withAlpha(45)) : null,
  ),
  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
);

Widget _small(String text) => Text(
  text.toUpperCase(),
  style: const TextStyle(color: muted, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.4),
);

Widget _status(String status) {
  final (label, bg) = switch (status) {
    'PUBLISHED' => ('Published', const Color(0xffe6f0d5)),
    'DRAFT' => ('Draft', const Color(0xfff3e8df)),
    'CLOSED' => ('Closed', const Color(0xffe4edf5)),
    'ACCEPTED' => ('Accepted', const Color(0xffe6f0d5)),
    'REJECTED' => ('Rejected', const Color(0xfffdecea)),
    'SENT' => ('In progress', butter),
    _ => (status, const Color(0xfff3e8df)),
  };
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
    child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: ink)),
  );
}

String _day(dynamic iso) {
  final s = str(iso);
  return s.length >= 10 ? s.substring(0, 10) : s;
}

// ---------- Home ----------
class RecruiterOverview extends StatelessWidget {
  final Api api;
  final ValueChanged<int> go;
  const RecruiterOverview(this.api, this.go, {super.key});

  Widget _stat(String label, dynamic value, Color color) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Text('$value', style: titleStyle.copyWith(fontSize: 34)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Loaded<Json>(
    () async => await api.request('/recruiter/dashboard') as Json,
    (d, refresh) {
      final hour = DateTime.now().hour;
      final hello = hour < 12 ? 'Good morning' : hour < 18 ? 'Good afternoon' : 'Good evening';
      final recent = List<Json>.from(d['recentApplications'] ?? []);
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: pad,
        children: [
          _small('Organization / Overview'),
          const SizedBox(height: 6),
          Text('$hello, ${str(d['companyName'])}.', style: titleStyle.copyWith(fontSize: 32)),
          const SizedBox(height: 6),
          const Text('Here is an overview of your recruitment activity.', style: TextStyle(color: muted)),
          gap,
          Row(
            children: [
              Expanded(child: _stat('Active jobs', d['activeJobs'], sky)),
              const SizedBox(width: 12),
              Expanded(child: _stat('Applications', d['totalApplications'], butter)),
            ],
          ),
          const SizedBox(height: 12),
          _stat('In progress', d['inProgress'], card),
          gap,
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: ink,
                    side: const BorderSide(color: ink),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => open(
                    context,
                    Scaffold(appBar: AppBar(title: const Text('Talent search')), body: Directory(api)),
                  ),
                  icon: const Icon(Icons.search),
                  label: const Text('Search talent'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () async {
                    final done = await open<bool>(context, OfferForm(api));
                    if (done == true) await refresh();
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Publish a job'),
                ),
              ),
            ],
          ),
          heading('Recent applications'),
          if (recent.isEmpty) const Text('No applications received yet.'),
          for (final a in recent)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _box([
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        [a['firstName'], a['lastName']].whereType<String>().join(' '),
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                      ),
                    ),
                    _status(str(a['status'])),
                  ],
                ),
                const SizedBox(height: 4),
                Text('${str(a['jobTitle'])} · ${_day(a['appliedAt'])}', style: const TextStyle(color: muted)),
              ]),
            ),
          if (recent.isNotEmpty)
            TextButton(onPressed: () => go(2), child: const Text('Manage all applications →')),
        ],
      );
    },
  );
}

// ---------- Offers ----------
class OffersScreen extends StatelessWidget {
  final Api api;
  const OffersScreen(this.api, {super.key});

  @override
  Widget build(BuildContext context) => Loaded<List<Json>>(
    () => api.list('/offers/mine'),
    (offers, refresh) => ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: pad,
      children: [
        heading('My offers'),
        FilledButton.icon(
          onPressed: () async {
            final done = await open<bool>(context, OfferForm(api));
            if (done == true) await refresh();
          },
          icon: const Icon(Icons.add),
          label: const Text('Create offer'),
        ),
        gap,
        if (offers.isEmpty) const Text('You have not created any offers yet.'),
        for (final o in offers)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _OfferCard(api, o, refresh),
          ),
      ],
    ),
  );
}

class _OfferCard extends StatelessWidget {
  final Api api;
  final Json o;
  final Future<void> Function() refresh;
  const _OfferCard(this.api, this.o, this.refresh);

  Future<void> _setStatus(BuildContext context, String value) async {
    try {
      await api.request('/offers/${o['id']}/status?value=$value', method: 'PATCH');
      await refresh();
    } catch (e) {
      if (context.mounted) notice(context, e);
    }
  }

  Future<void> _delete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Delete this offer?'),
        content: Text(str(o['title'])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await api.request('/offers/${o['id']}', method: 'DELETE');
      await refresh();
    } catch (e) {
      if (context.mounted) notice(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final skills = List<String>.from(o['requiredSkills'] ?? []);
    final published = o['status'] == 'PUBLISHED';
    return _box([
      Row(
        children: [
          Expanded(
            child: Text(str(o['title']), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
          ),
          _status(str(o['status'])),
        ],
      ),
      const SizedBox(height: 4),
      Text(
        [str(o['companyName']), str(o['location']), str(o['contractType'])].where((x) => x.isNotEmpty).join(' · '),
        style: const TextStyle(color: muted),
      ),
      if (str(o['deadline']).isNotEmpty) ...[
        const SizedBox(height: 4),
        Text('Apply by ${_day(o['deadline'])}', style: const TextStyle(color: muted)),
      ],
      if (skills.isNotEmpty) ...[const SizedBox(height: 10), chips(skills)],
      const SizedBox(height: 8),
      Wrap(
        spacing: 4,
        children: [
          TextButton(
            onPressed: () => _setStatus(context, published ? 'CLOSED' : 'PUBLISHED'),
            child: Text(published ? 'Close' : 'Publish'),
          ),
          TextButton(
            onPressed: () async {
              final done = await open<bool>(context, OfferForm(api, offer: o));
              if (done == true) await refresh();
            },
            child: const Text('Edit'),
          ),
          TextButton(onPressed: () => _delete(context), child: const Text('Delete')),
        ],
      ),
    ]);
  }
}

// ---------- Create / edit an offer ----------
class OfferForm extends StatefulWidget {
  final Api api;
  final Json? offer;
  const OfferForm(this.api, {this.offer, super.key});
  @override
  State<OfferForm> createState() => _OfferFormState();
}

class _OfferFormState extends State<OfferForm> {
  static const contracts = ['CDI', 'CDD', 'STAGE', 'FREELANCE', 'ALTERNANCE'];
  late final title = TextEditingController(text: str(widget.offer?['title']));
  late final company = TextEditingController(text: str(widget.offer?['companyName']));
  late final location = TextEditingController(text: str(widget.offer?['location']));
  late final skills = TextEditingController(
    text: List<String>.from(widget.offer?['requiredSkills'] ?? []).join(', '),
  );
  late final description = TextEditingController(text: str(widget.offer?['description']));
  late String contract = contracts.contains(widget.offer?['contractType']) ? widget.offer!['contractType'] : 'CDI';
  late String status = widget.offer?['status'] ?? 'PUBLISHED';
  late String deadline = _day(widget.offer?['deadline']);
  bool busy = false;
  String error = '';

  @override
  void initState() {
    super.initState();
    // Prefill the company name from the profile when creating a new offer
    if (widget.offer == null) {
      widget.api.request('/recruiter/profile').then((p) {
        if (mounted && company.text.isEmpty) company.text = str((p as Json)['companyName']);
      }).catchError((_) {});
    }
  }

  @override
  void dispose() {
    for (final c in [title, company, location, skills, description]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(deadline) ?? now.add(const Duration(days: 30)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365 * 3)),
    );
    if (picked != null) setState(() => deadline = picked.toIso8601String().substring(0, 10));
  }

  Future<void> save() async {
    final list = words(skills.text);
    if (title.text.trim().isEmpty || company.text.trim().isEmpty || description.text.trim().isEmpty || list.isEmpty) {
      setState(() => error = 'Title, company, description and at least one skill are required.');
      return;
    }
    setState(() { busy = true; error = ''; });
    try {
      await widget.api.request(
        widget.offer == null ? '/offers' : '/offers/${widget.offer!['id']}',
        method: widget.offer == null ? 'POST' : 'PUT',
        data: {
          'title': title.text.trim(),
          'companyName': company.text.trim(),
          'location': location.text.trim(),
          'description': description.text.trim(),
          'contractType': contract,
          'requiredSkills': list,
          'deadline': deadline.isEmpty ? null : deadline,
          'status': status,
        },
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() { busy = false; error = '$e'; });
    }
  }

  Widget _f(TextEditingController c, String label, {int lines = 1, String? hint}) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: TextField(
      controller: c,
      minLines: lines,
      maxLines: lines == 1 ? 1 : lines + 2,
      decoration: InputDecoration(labelText: label, hintText: hint),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.offer == null ? 'Create offer' : 'Edit offer')),
    body: ListView(
      padding: pad,
      children: [
        _box([
          _small('Offer'),
          _f(title, 'Job title'),
          _f(company, 'Company name'),
          _f(location, 'Location'),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: contract,
            decoration: const InputDecoration(labelText: 'Contract type'),
            items: [for (final c in contracts) DropdownMenuItem(value: c, child: Text(c))],
            onChanged: (v) => setState(() => contract = v ?? contract),
          ),
          _f(skills, 'Required skills', hint: 'React, Java, SQL'),
          _f(description, 'Description', lines: 5),
        ]),
        gap,
        _box([
          _small('Publication'),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: status,
            decoration: const InputDecoration(labelText: 'Status'),
            items: const [
              DropdownMenuItem(value: 'PUBLISHED', child: Text('Published')),
              DropdownMenuItem(value: 'DRAFT', child: Text('Draft')),
              DropdownMenuItem(value: 'CLOSED', child: Text('Closed')),
            ],
            onChanged: (v) => setState(() => status = v ?? status),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: Text(deadline.isEmpty ? 'No deadline' : 'Apply by $deadline')),
              TextButton(onPressed: pickDate, child: const Text('Pick a date')),
              if (deadline.isNotEmpty)
                TextButton(onPressed: () => setState(() => deadline = ''), child: const Text('Clear')),
            ],
          ),
        ]),
        if (error.isNotEmpty) ...[
          gap,
          Text(error, style: const TextStyle(color: Color(0xffb3261e))),
        ],
        gap,
        FilledButton(
          onPressed: busy ? null : save,
          child: Text(busy ? 'Saving…' : (widget.offer == null ? 'Publish offer' : 'Save changes')),
        ),
      ],
    ),
  );
}

// ---------- Applications received ----------
class ApplicationsScreen extends StatelessWidget {
  final Api api;
  const ApplicationsScreen(this.api, {super.key});

  @override
  Widget build(BuildContext context) => Loaded<List<Json>>(
    () => api.list('/recruiter/applications'),
    (apps, refresh) => ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: pad,
      children: [
        heading('Applications'),
        if (apps.isEmpty) const Text('No applications received yet.'),
        for (final a in apps)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: card,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () async {
                  await open(context, ApplicationDetails(api, a['id']));
                  await refresh();
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: ink.withAlpha(45)),
                  ),
                  child: Row(
                    children: [
                      avatar([a['firstName'], a['lastName']].whereType<String>().join(' ')),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              [a['firstName'], a['lastName']].whereType<String>().join(' '),
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                            ),
                            Text('${str(a['jobTitle'])} · ${_day(a['appliedAt'])}',
                                style: const TextStyle(color: muted)),
                          ],
                        ),
                      ),
                      _status(str(a['status'])),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class ApplicationDetails extends StatefulWidget {
  final Api api;
  final dynamic id;
  const ApplicationDetails(this.api, this.id, {super.key});
  @override
  State<ApplicationDetails> createState() => _ApplicationDetailsState();
}

class _ApplicationDetailsState extends State<ApplicationDetails> {
  late Future<Json> future = load();
  Future<Json> load() async => await widget.api.request('/recruiter/applications/${widget.id}') as Json;

  Future<void> decide(String status) async {
    try {
      await widget.api.request('/recruiter/applications/${widget.id}/status', method: 'PATCH', data: {'status': status});
      setState(() => future = load());
      if (mounted) notice(context, status == 'ACCEPTED' ? 'Application accepted.' : 'Application rejected.');
    } catch (e) {
      if (mounted) notice(context, e);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Application')),
    body: FutureBuilder<Json>(
      future: future,
      builder: (context, s) {
        if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
        if (s.hasError) return Center(child: Text('${s.error}'));
        final d = s.data!;
        final a = d['application'] as Json;
        final cv = d['cv'] as Json?;
        final name = [a['firstName'], a['lastName']].whereType<String>().join(' ');
        return ListView(
          padding: pad,
          children: [
            _box([
              Row(children: [Expanded(child: Text(name, style: titleStyle.copyWith(fontSize: 24))), _status(str(a['status']))]),
              const SizedBox(height: 4),
              Text('${str(a['jobTitle'])} · ${_day(a['appliedAt'])}', style: const TextStyle(color: muted)),
              const SizedBox(height: 14),
              _small('Email'), Text(str(d['email']).isEmpty ? 'Not added' : str(d['email'])),
              const SizedBox(height: 10),
              _small('Phone'), Text(str(d['phone']).isEmpty ? 'Not added' : str(d['phone'])),
            ]),
            gap,
            _box([
              _small('Cover letter'),
              const SizedBox(height: 6),
              Text(str(d['coverLetter']).isEmpty ? 'No cover letter.' : str(d['coverLetter']), style: const TextStyle(height: 1.5)),
            ]),
            gap,
            _box([
              _small('CV'),
              const SizedBox(height: 6),
              if (cv == null)
                const Text('No CV.')
              else ...[
                if (cv['hasDocument'] == true) Text('PDF: ${str(cv['filename'])}'),
                if (str(cv['summary']).isNotEmpty) Text(str(cv['summary']), style: const TextStyle(height: 1.5)),
                if (str(cv['skills']).isNotEmpty) ...[const SizedBox(height: 8), chips(words(str(cv['skills'])))],
              ],
            ]),
            gap,
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: ink,
                      side: const BorderSide(color: ink),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () => decide('REJECTED'),
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: FilledButton(onPressed: () => decide('ACCEPTED'), child: const Text('Accept'))),
              ],
            ),
          ],
        );
      },
    ),
  );
}