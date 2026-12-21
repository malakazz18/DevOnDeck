
import 'package:flutter/material.dart';
import 'api.dart';
import 'jobs.dart';
import 'ui.dart';

class Organizations extends StatefulWidget {
  final Api api;

  const Organizations(this.api, {super.key});

  @override
  State<Organizations> createState() => _OrganizationsState();
}

class _OrganizationsState extends State<Organizations> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    return Loaded(
      // CORRECTION : véritable route du backend
      () => widget.api.list('/recruiters'),
      (organizations, refresh) {
        final results = organizations.where((org) {
          final text = [
            str(org['companyName']),
            str(org['domain']),
            str(org['location']),
            str(org['description']),
          ].join(' ').toLowerCase();

          return text.contains(query);
        }).toList();

        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: pad,
          children: [
            heading('Organizations'),

            const Text(
              'Discover recruiters and organizations on DevOnDeck.',
            ),

            gap,

            TextFormField(
              decoration: const InputDecoration(
                hintText: 'Search organizations...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) {
                setState(() {
                  query = value.trim().toLowerCase();
                });
              },
            ),

            gap,

            if (results.isEmpty)
              panel([
                const Icon(
                  Icons.business_outlined,
                  size: 40,
                ),
                gap,
                Text(
                  query.isEmpty
                      ? 'No organizations available yet.'
                      : 'No organizations found.',
                ),
              ]),

            for (final org in results)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Material(
                  color: card,
                  borderRadius: radius,
                  child: InkWell(
                    borderRadius: radius,
                    onTap: () {
                      open(
                        context,
                        RecruiterProfile(
                          api: widget.api,
                          recruiter: org,
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: sky,
                                  borderRadius: radius,
                                ),
                                child: const Icon(
                                  Icons.business_outlined,
                                  color: ink,
                                  size: 27,
                                ),
                              ),

                              const SizedBox(width: 12),

                              Expanded(
                                child: Text(
                                  str(org['companyName']).isEmpty
                                      ? 'Organization'
                                      : str(org['companyName']),
                                  style: titleStyle.copyWith(
                                    fontSize: 18,
                                  ),
                                ),
                              ),

                              const Icon(Icons.chevron_right),
                            ],
                          ),

                          if (str(org['domain']).isNotEmpty) ...[
                            gap,
                            Text(
                              str(org['domain']),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],

                          if (str(org['location']).isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 17,
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(str(org['location'])),
                                ),
                              ],
                            ),
                          ],

                          if (str(org['description']).isNotEmpty) ...[
                            gap,
                            Text(
                              str(org['description']),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],

                          const SizedBox(height: 12),

                          Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              'View Profile →',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class RecruiterProfile extends StatelessWidget {
  final Api api;
  final Json recruiter;

  const RecruiterProfile({
    required this.api,
    required this.recruiter,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final id = recruiter['id'];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Organization Profile'),
      ),
      body: SafeArea(
        child: Loaded(
          // CORRECTION : véritable route du profil
          () => api.request('/recruiters/$id'),
          (company, refresh) {
            final jobs = (company['jobs'] as List? ?? [])
                .cast<Json>();

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: pad,
              children: [
                panel([
                  Center(
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: sky,
                        borderRadius: radius,
                      ),
                      child: const Icon(
                        Icons.business_outlined,
                        size: 42,
                        color: ink,
                      ),
                    ),
                  ),

                  gap,

                  Center(
                    child: Text(
                      str(company['companyName']),
                      textAlign: TextAlign.center,
                      style: titleStyle.copyWith(fontSize: 23),
                    ),
                  ),

                  if (str(company['domain']).isNotEmpty) ...[
                    gap,
                    Center(
                      child: Text(str(company['domain'])),
                    ),
                  ],
                ]),

                heading('About the organization'),

                panel([
                  Text(
                    str(company['description']).isEmpty
                        ? 'No description available.'
                        : str(company['description']),
                  ),
                ]),

                if (str(company['location']).isNotEmpty) ...[
                  heading('Location'),
                  panel([
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(str(company['location'])),
                        ),
                      ],
                    ),
                  ]),
                ],

                if (str(company['website']).isNotEmpty) ...[
                  heading('Website'),
                  panel([
                    SelectableText(str(company['website'])),
                  ]),
                ],

                heading('Job Offers (${jobs.length})'),

                if (jobs.isEmpty)
                  panel([
                    const Icon(
                      Icons.work_outline,
                      size: 35,
                    ),
                    gap,
                    const Text(
                      'No job offers available at the moment.',
                    ),
                  ]),

                for (final job in jobs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _JobOfferCard(
                      job: job,
                      companyName: str(company['companyName']),
                      onApply: () => applyForJob(context, api, job),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _JobOfferCard extends StatelessWidget {
  final Json job;
  final String companyName;
  final VoidCallback onApply;

  const _JobOfferCard({
    required this.job,
    required this.companyName,
    required this.onApply,
  });

  @override
  Widget build(BuildContext context) {
    final title = str(job['title']);
    final initial = companyName.isEmpty ? 'D' : companyName[0].toUpperCase();
    final details = <Widget>[
      if (str(job['location']).isNotEmpty)
        _offerDetail(Icons.location_on_outlined, str(job['location'])),
      if (str(job['contractType']).isNotEmpty)
        _offerDetail(Icons.work_outline, str(job['contractType'])),
      if (str(job['workMode']).isNotEmpty)
        _offerDetail(Icons.laptop_outlined, str(job['workMode'])),
    ];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: card,
        border: Border.all(color: ink.withAlpha(35)),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: ink.withAlpha(18),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: butter,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  initial,
                  style: titleStyle.copyWith(fontSize: 21),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title.isEmpty ? 'Job offer' : title,
                      style: titleStyle.copyWith(fontSize: 18),
                    ),
                    const SizedBox(height: 3),
                    Text(companyName, style: TextStyle(color: muted)),
                  ],
                ),
              ),
            ],
          ),
          if (details.isNotEmpty) ...[
            const SizedBox(height: 16),
            Wrap(spacing: 8, runSpacing: 8, children: details),
          ],
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 14),
          Text(
            'About the position',
            style: titleStyle.copyWith(fontSize: 18),
          ),
          const SizedBox(height: 8),
          Text(
            str(job['description']).isEmpty
                ? 'Discover this opportunity and learn more about the position.'
                : str(job['description']),
            style: TextStyle(color: muted, height: 1.65),
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: sky,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Interested in this opportunity?',
                  style: titleStyle.copyWith(fontSize: 19),
                ),
                const SizedBox(height: 6),
                Text(
                  'Send your CV and a personal message to the organization.',
                  style: TextStyle(color: ink.withAlpha(190), height: 1.5),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onApply,
                    icon: const Icon(Icons.send_outlined),
                    label: const Text('Apply now'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Widget _offerDetail(IconData icon, String label) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
  decoration: BoxDecoration(
    color: butter.withAlpha(120),
    borderRadius: BorderRadius.circular(8),
  ),
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 15, color: ink),
      const SizedBox(width: 5),
      Text(
        label,
        style: const TextStyle(
          color: ink,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  ),
);
