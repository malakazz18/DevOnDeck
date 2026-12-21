import 'package:flutter/material.dart';
import 'api.dart';
import 'ui.dart';
import 'documents.dart';

// Couleurs des statuts
const acceptedColor = Color(0xffdfe8d7);
const rejectedColor = Color(0xffeedbd5);

String statusLabel(String status) {
  return switch (status) {
    'SENT' => 'Pending',
    'ACCEPTED' => 'Accepted',
    'REJECTED' => 'Rejected',
    _ => status,
  };
}

Color statusColor(String status) {
  return switch (status) {
    'SENT' => butter,
    'ACCEPTED' => acceptedColor,
    'REJECTED' => rejectedColor,
    _ => sky,
  };
}

// ============================================
// PAGE 1 : LISTE DES CANDIDATURES
// ============================================

class RecruiterApplications extends StatefulWidget {
  final Api api;

  const RecruiterApplications({required this.api, super.key});

  @override
  State<RecruiterApplications> createState() => _RecruiterApplicationsState();
}

class _RecruiterApplicationsState extends State<RecruiterApplications> {
  String search = '';
  String filter = 'ALL';

  final searchController = TextEditingController();

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // Formatage de la date
  String formatDate(dynamic value) {
    final date = DateTime.tryParse(str(value));

    if (date == null) return '—';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  // Carte statistique
  Widget statCard(String label, int value, Color color) {
    return panel([
      Text('$value', style: titleStyle.copyWith(fontSize: 32)),

      const SizedBox(height: 8),

      Text(label),
    ], color: color);
  }

  // Badge du statut
  Widget statusBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),

      decoration: BoxDecoration(
        color: statusColor(status),
        borderRadius: BorderRadius.circular(20),
      ),

      child: Text(
        statusLabel(status),

        style: const TextStyle(
          color: ink,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }

  // Carte d'une candidature
  Widget applicationCard(Json application, Future<void> Function() refresh) {
    final name = fullName(application);
    final status = str(application['status']);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),

      child: panel([
        Row(
          children: [
            avatar(name),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [
                  Text(
                    name.isEmpty ? 'Candidate' : name,

                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    str(application['jobTitle']),

                    style: const TextStyle(color: muted),
                  ),
                ],
              ),
            ),
          ],
        ),

        gap,

        Wrap(
          spacing: 12,
          runSpacing: 8,

          crossAxisAlignment: WrapCrossAlignment.center,

          children: [
            statusBadge(status),

            Text(
              'Applied on ${formatDate(application['appliedAt'])}',

              style: const TextStyle(color: muted, fontSize: 12),
            ),
          ],
        ),

        gap,

        // Consulter la candidature
        SizedBox(
          width: double.infinity,

          child: FilledButton.icon(
            icon: const Icon(Icons.visibility_outlined),

            label: const Text('View application'),

            onPressed: () async {
              await open(
                context,

                RecruiterApplicationDetails(
                  api: widget.api,
                  applicationId: application['id'] as int,
                ),
              );

              if (mounted) {
                await refresh();
              }
            },
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Loaded<List<Json>>(widget.api.getRecruiterApplications, (
      applications,
      refresh,
    ) {
      // Statistiques
      final pending = applications.where((a) => a['status'] == 'SENT').length;

      final accepted = applications
          .where((a) => a['status'] == 'ACCEPTED')
          .length;

      final rejected = applications
          .where((a) => a['status'] == 'REJECTED')
          .length;

      // Recherche et filtrage
      final filteredApplications = applications.where((application) {
        final text = [
          application['firstName'],
          application['lastName'],
          application['jobTitle'],
        ].map(str).join(' ').toLowerCase();

        return (filter == 'ALL' || application['status'] == filter) &&
            text.contains(search.trim().toLowerCase());
      }).toList();

      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),

        padding: pad,

        children: [
          const Text(
            'ORGANIZATION WORKSPACE',

            style: TextStyle(color: muted, fontSize: 11, letterSpacing: 1.5),
          ),

          gap,

          Text('Manage Applications', style: titleStyle.copyWith(fontSize: 32)),

          const SizedBox(height: 8),

          const Text(
            'Review candidates and manage your recruitment process.',
            style: TextStyle(color: muted),
          ),

          gap,

          // Première ligne des statistiques
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Expanded(
                child: statCard('Total Applications', applications.length, sky),
              ),

              const SizedBox(width: 10),

              Expanded(child: statCard('Pending', pending, butter)),
            ],
          ),

          gap,

          // Deuxième ligne des statistiques
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Expanded(child: statCard('Accepted', accepted, acceptedColor)),

              const SizedBox(width: 10),

              Expanded(child: statCard('Rejected', rejected, rejectedColor)),
            ],
          ),

          gap,

          // Recherche
          TextField(
            controller: searchController,

            decoration: InputDecoration(
              hintText: 'Search candidates...',
              prefixIcon: const Icon(Icons.search),

              suffixIcon: search.isNotEmpty
                  ? IconButton(
                      tooltip: 'Clear search',

                      icon: const Icon(Icons.close),

                      onPressed: () {
                        searchController.clear();

                        setState(() {
                          search = '';
                        });
                      },
                    )
                  : null,
            ),

            onChanged: (value) {
              setState(() {
                search = value;
              });
            },
          ),

          gap,

          // Filtre par statut
          panel([
            DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: filter,
                isExpanded: true,

                items: const [
                  DropdownMenuItem(value: 'ALL', child: Text('All statuses')),

                  DropdownMenuItem(value: 'SENT', child: Text('Pending')),

                  DropdownMenuItem(value: 'ACCEPTED', child: Text('Accepted')),

                  DropdownMenuItem(value: 'REJECTED', child: Text('Rejected')),
                ],

                onChanged: (value) {
                  setState(() {
                    filter = value ?? 'ALL';
                  });
                },
              ),
            ),
          ]),

          gap,

          // Actualiser
          OutlinedButton.icon(
            onPressed: refresh,
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh'),
          ),

          heading('Received Applications'),

          // Liste vide
          if (filteredApplications.isEmpty)
            panel([
              const Icon(Icons.assignment_outlined, size: 40, color: muted),

              gap,

              const Text('No applications found', style: titleStyle),

              const SizedBox(height: 8),

              Text(
                applications.isEmpty
                    ? 'You have not received any applications yet.'
                    : 'No applications match your search.',
              ),
            ]),

          // Affichage des candidatures
          for (final application in filteredApplications)
            applicationCard(application, refresh),
        ],
      );
    });
  }
}

// ============================================
// PAGE 2 : DETAILS D'UNE CANDIDATURE
// ============================================

class RecruiterApplicationDetails extends StatefulWidget {
  final Api api;
  final int applicationId;

  const RecruiterApplicationDetails({
    required this.api,
    required this.applicationId,
    super.key,
  });

  @override
  State<RecruiterApplicationDetails> createState() =>
      _RecruiterApplicationDetailsState();
}

class _RecruiterApplicationDetailsState
    extends State<RecruiterApplicationDetails> {
  bool busy = false;
  bool downloading = false;

  Api get api => widget.api;

  int get applicationId => widget.applicationId;

  bool get locked => busy || downloading;

  // ============================================
  // MODIFICATION DU STATUT
  // ============================================

  Future<void> updateStatus(
    String status,
    Future<void> Function() refresh,
  ) async {
    if (locked) return;

    setState(() {
      busy = true;
    });

    try {
      await api.updateApplicationStatus(applicationId, status);

      if (!mounted) return;

      await refresh();

      if (!mounted) return;

      notice(context, 'Application status updated successfully.');
    } catch (e) {
      if (mounted) {
        notice(context, e);
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  // ============================================
  // DEV-13 : TELECHARGEMENT DU CV PDF
  // ============================================

  Future<void> downloadCV(String filename) async {
    if (locked) return;

    setState(() {
      downloading = true;
    });

    try {
      // 1. Récupérer le PDF depuis Spring Boot
      final bytes = await api.downloadApplicationCV(applicationId);

      if (!mounted) return;

      if (bytes.isEmpty) {
        throw const ApiError('The CV file is empty.');
      }

      // 2. Définir le nom du fichier
      final name = filename.trim().isEmpty
          ? 'candidate-cv-$applicationId.pdf'
          : filename;

      // 3. Enregistrer le PDF sur Android
      final saved = await savePdfDocument(bytes, name);

      if (!mounted) return;

      // 4. Afficher le résultat
      if (saved) {
        notice(context, 'CV downloaded successfully.');
      } else {
        notice(context, 'Download cancelled.');
      }
    } catch (e) {
      if (mounted) {
        notice(context, e);
      }
    } finally {
      if (mounted) {
        setState(() {
          downloading = false;
        });
      }
    }
  }

  // Affichage d'une information
  Widget information(String label, dynamic value) {
    final text = str(value);

    return Padding(
      padding: const EdgeInsets.only(bottom: 15),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Text(
            label,

            style: const TextStyle(fontWeight: FontWeight.bold, color: ink),
          ),

          const SizedBox(height: 5),

          Text(
            text.isEmpty ? 'Not provided' : text,

            style: const TextStyle(color: muted, height: 1.5),
          ),
        ],
      ),
    );
  }

  // Badge du statut
  Widget detailStatusBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),

      decoration: BoxDecoration(
        color: statusColor(status),
        borderRadius: BorderRadius.circular(20),
      ),

      child: Text(
        statusLabel(status),

        style: const TextStyle(fontWeight: FontWeight.bold, color: ink),
      ),
    );
  }

  // ============================================
  // BOUTON DE TELECHARGEMENT DU CV
  // ============================================

  Widget downloadButton(String filename) {
    return SizedBox(
      width: double.infinity,

      child: FilledButton.icon(
        icon: downloading
            ? const SizedBox(
                width: 18,
                height: 18,

                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.download_outlined),

        label: Text(downloading ? 'Downloading...' : 'Download CV'),

        onPressed: locked ? null : () => downloadCV(filename),
      ),
    );
  }

  // ============================================
  // BOUTONS DE MODIFICATION DU STATUT
  // ============================================

  Widget statusActions(String currentStatus, Future<void> Function() refresh) {
    if (currentStatus == 'ACCEPTED') {
      return const SizedBox.shrink();
    }

    return panel([
      const Text(
        'Choose the new status for this application.',
        style: TextStyle(color: muted),
      ),

      gap,

      // Accepter
      SizedBox(
        width: double.infinity,

        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xff436348),
            foregroundColor: Colors.white,
          ),

          icon: const Icon(Icons.check_circle_outline),

          label: const Text('Accept'),

          onPressed: locked || currentStatus == 'ACCEPTED'
              ? null
              : () => updateStatus('ACCEPTED', refresh),
        ),
      ),

      gap,

      // Refuser
      SizedBox(
        width: double.infinity,

        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xffa64d4d),
            foregroundColor: Colors.white,
          ),

          icon: const Icon(Icons.cancel_outlined),

          label: const Text('Reject'),

          onPressed: locked || currentStatus == 'REJECTED'
              ? null
              : () => updateStatus('REJECTED', refresh),
        ),
      ),

      gap,

      // Remettre en attente
      SizedBox(
        width: double.infinity,

        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: butter,
            foregroundColor: ink,
          ),

          icon: const Icon(Icons.access_time),

          label: const Text('Set as pending'),

          onPressed: locked || currentStatus == 'SENT'
              ? null
              : () => updateStatus('SENT', refresh),
        ),
      ),

      if (busy) ...[
        gap,

        const Center(child: CircularProgressIndicator()),

        gap,

        const Center(
          child: Text(
            'Updating application...',
            style: TextStyle(color: muted),
          ),
        ),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !locked,

      child: Scaffold(
        appBar: AppBar(title: const Text('Application Details')),

        body: SafeArea(
          child: Loaded<Json>(() => api.getApplicationDetails(applicationId), (
            details,
            refresh,
          ) {
            final application = details['application'] as Json;

            final cv = details['cv'] as Json?;

            final name = fullName(application);

            final status = str(application['status']);

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),

              padding: pad,

              children: [
                // INFORMATIONS DU CANDIDAT
                panel([
                  Row(
                    children: [
                      avatar(name, size: 56),

                      const SizedBox(width: 12),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,

                          children: [
                            Text(
                              name.isEmpty ? 'Candidate' : name,

                              style: titleStyle,
                            ),

                            const SizedBox(height: 5),

                            Text(
                              str(application['jobTitle']),

                              style: const TextStyle(color: muted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  gap,

                  detailStatusBadge(status),

                  const Divider(height: 32),

                  information('Email', details['email']),

                  information('Phone', details['phone']),
                ]),

                // LETTRE DE MOTIVATION
                heading('Cover Letter'),

                panel([
                  Text(
                    str(details['coverLetter']).isEmpty
                        ? 'No cover letter provided.'
                        : str(details['coverLetter']),

                    style: const TextStyle(height: 1.6),
                  ),
                ]),

                // CV DU CANDIDAT
                heading('Candidate CV'),

                if (cv == null)
                  panel([const Text('No CV available.')])
                else
                  panel([
                    information('Professional Summary', cv['summary']),

                    information('Skills', cv['skills']),

                    information('Experience', cv['experience']),

                    information('Education', cv['education']),

                    // Entrées supplémentaires
                    for (final entry in (cv['entries'] as List? ?? []))
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,

                        children: [
                          const Divider(),

                          information('Title', entry['title']),

                          information('Category', entry['category']),

                          information('Organization', entry['organization']),

                          information('Location', entry['location']),

                          information('Start date', entry['startMonth']),

                          information('End date', entry['endMonth']),

                          information('Description', entry['description']),
                        ],
                      ),

                    // ====================================
                    // FICHIER PDF JOINT
                    // ====================================
                    if (cv['hasDocument'] == true) ...[
                      const Divider(),

                      const Text(
                        'Attached CV',

                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: ink,
                        ),
                      ),

                      gap,

                      Row(
                        children: [
                          const Icon(
                            Icons.picture_as_pdf_outlined,
                            color: ink,
                            size: 32,
                          ),

                          const SizedBox(width: 12),

                          Expanded(
                            child: Text(
                              str(cv['filename']).isEmpty
                                  ? 'Candidate CV'
                                  : str(cv['filename']),

                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),

                      gap,

                      // NOUVEAU : BOUTON DOWNLOAD CV
                      downloadButton(str(cv['filename'])),
                    ] else ...[
                      const Divider(),

                      const Text(
                        'No PDF document attached.',
                        style: TextStyle(color: muted),
                      ),
                    ],
                  ]),

                // MODIFICATION DU STATUT
                heading('Update Application Status'),

                statusActions(status, refresh),

                gap,

                // ACTUALISATION
                OutlinedButton.icon(
                  onPressed: locked ? null : refresh,

                  icon: const Icon(Icons.refresh),

                  label: const Text('Refresh details'),
                ),

                gap,
              ],
            );
          }),
        ),
      ),
    );
  }
}
