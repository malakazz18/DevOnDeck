import 'package:flutter/material.dart';
import 'api.dart';
import 'ui.dart';
import 'reclamations.dart';

class CompanyProfile extends StatefulWidget {
  final Api api;
  const CompanyProfile(this.api, {super.key});
  @override
  State<CompanyProfile> createState() => _CompanyProfileState();
}

class _CompanyProfileState extends State<CompanyProfile> {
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
  bool loaded = false, busy = false, editing = false;
  String error = '', email = '';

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
      email = str(p['email']);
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
      if (mounted) {
        setState(() => editing = false);
        notice(context, 'Profile saved.');
      }
    } catch (e) {
      if (mounted) notice(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      !loaded
        ? Center(
            child: error.isEmpty
                ? const CircularProgressIndicator()
                : TextButton(onPressed: load, child: Text('$error Try again')),
          )
        : ListView(
            padding: pad,
            children: editing ? editForm() : profileView(),
          );

  // ---------- Helpers (same look as the website: soft cards, small caps labels) ----------
  Widget _card(List<Widget> children) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: card,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: ink.withAlpha(45)),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
  );

  Widget _label(String text) => Text(
    text.toUpperCase(),
    style: const TextStyle(
      color: muted,
      fontSize: 11,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.4,
    ),
  );

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label),
        const SizedBox(height: 4),
        Text(
          value.isEmpty ? 'Not added' : value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: value.isEmpty ? FontWeight.w400 : FontWeight.w700,
            color: value.isEmpty ? muted : ink,
          ),
        ),
      ],
    ),
  );

  String _v(String k) => fields[k]!.text.trim();

  // ---------- Read-only view ----------
  List<Widget> profileView() {
    final company = _v('companyName');
    final subtitle = [_v('domain'), _v('location')].where((x) => x.isNotEmpty).join(' · ');
    return [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: sky, borderRadius: BorderRadius.circular(14)),
        child: Row(
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: ink,
              foregroundColor: butter,
              child: Text(
                company.isEmpty ? 'C' : company.characters.first.toUpperCase(),
                style: titleStyle.copyWith(color: butter),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(company.isEmpty ? 'Your company' : company,
                      style: titleStyle.copyWith(fontSize: 26)),
                  if (subtitle.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(subtitle, style: const TextStyle(color: ink)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      gap,
      _card([
        _label('About'),
        const SizedBox(height: 8),
        Text(
          _v('description').isEmpty ? 'Not added' : _v('description'),
          style: const TextStyle(fontSize: 16, height: 1.6, color: muted),
        ),
      ]),
      gap,
      _card([
        _row('Contact person', [_v('firstName'), _v('lastName')].where((x) => x.isNotEmpty).join(' ')),
        _row('Email', email),
        _row('Phone', _v('phone')),
        _row('Industry', _v('domain')),
        _row('Location', _v('location')),
        _row('Website', _v('website')),
      ]),
      gap,
      FilledButton.icon(
        onPressed: () => setState(() => editing = true),
        icon: const Icon(Icons.edit_outlined),
        label: const Text('Edit profile'),
      ),
    ];
  }

  // ---------- Edit form, grouped in two cards ----------
  Widget _field(String k) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: TextField(
      controller: fields[k],
      minLines: k == 'description' ? 4 : 1,
      maxLines: k == 'description' ? 6 : 1,
      keyboardType: k == 'phone'
          ? TextInputType.phone
          : k == 'website'
              ? TextInputType.url
              : TextInputType.text,
      decoration: InputDecoration(labelText: labels[k]),
    ),
  );

  List<Widget> editForm() => [
    Text('Edit profile', style: titleStyle.copyWith(fontSize: 26)),
    gap,
    _card([
      _label('Contact'),
      for (final k in ['firstName', 'lastName', 'phone']) _field(k),
    ]),
    gap,
    _card([
      _label('Company'),
      for (final k in ['companyName', 'domain', 'location', 'website', 'description']) _field(k),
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
            onPressed: busy
                ? null
                : () {
                    setState(() => editing = false);
                    load(); // restore the saved values
                  },
            child: const Text('Cancel'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: FilledButton(
            onPressed: busy ? null : save,
            child: Text(busy ? 'Saving…' : 'Save profile'),
          ),
        ),
      ],
    ),
  ];
}