
import 'package:flutter/material.dart';
import 'api.dart';
import 'jobs.dart';
import 'profiles.dart' show openDeveloperProfile;
import 'reclamations.dart' show SendReclamation;
import 'ui.dart' show avatar, fullName, open, str;
import 'visitor_desk.dart';

class VisitorScreen extends StatefulWidget {
  final Api api;
  final Json? user;
  final VoidCallback? onSignIn;
  final void Function({bool? developer})? onSignUp;
  final ValueChanged<Json>? onApply;

  const VisitorScreen({
    required this.api,
    required VoidCallback this.onSignIn,
    this.onSignUp,
    this.onApply,
    super.key,
  }) : user = null;

  const VisitorScreen.signedIn({
    required this.api,
    required Json this.user,
    super.key,
  }) : onSignIn = null,
       onSignUp = null,
       onApply = null;

  @override
  State<VisitorScreen> createState() => _VisitorScreenState();
}

class _VisitorScreenState extends State<VisitorScreen> {
  static const Color brown = Color(0xFF432F2E);
  static const Color blue = Color(0xFFC4DAE8);
  static const Color yellow = Color(0xFFFEEFB8);
  static const Color cream = Color(0xFFF7F2E7);
  static const Color white = Color(0xFFFFFCF7);
  static const Color muted = Color(0xFF8D7B70);
  static const Color border = Color(0xFFE4DCCF);

  final ScrollController _scrollController = ScrollController();

  final GlobalKey _overviewKey = GlobalKey();
  final GlobalKey _jobsKey = GlobalKey();
  final GlobalKey _developersKey = GlobalKey();
  final GlobalKey _developerSpaceKey = GlobalKey();
  final GlobalKey _organizationSpaceKey = GlobalKey();
  final GlobalKey _aboutKey = GlobalKey();

  List<Map<String, dynamic>> jobs = [];
  List<Map<String, dynamic>> developers = [];

  bool loadingJobs = true;
  bool loadingDevelopers = true;

  String jobsError = '';
  String developersError = '';

  String jobSearch = '';
  String developerSearch = '';

  bool nightMode = false;

  double get screenWidth => MediaQuery.of(context).size.width;

  bool get isSmallPhone => screenWidth < 360;

  bool get isMobile => screenWidth < 600;

  double get pagePadding =>
      screenWidth < 360 ? 12 : screenWidth < 600 ? 16 : 45;

  @override
  void initState() {
    super.initState();
    loadJobs();
    loadDevelopers();
    if (signedIn) _loadAccount();
  }

  Json? _profile;
  bool get signedIn => widget.user != null;
  bool get recruiter => widget.user?['role'] == 'RECRUITER';

  Future<void> _loadAccount() async {
    try {
      final profile = recruiter
          ? await widget.api.request('/recruiter/profile') as Json
          : await widget.api.profile();
      if (mounted) setState(() => _profile = profile);
    } on ApiError {
      // Keep showing the session identity if the profile is unavailable.
    }
  }

  void _workspace() => Navigator.pop(context);

  void _complain() => open<void>(context, SendReclamation(widget.api));

  Widget _accountButton({bool dark = false}) {
    final user = widget.user!;
    final name = [
      if (recruiter) str(_profile?['companyName']),
      if (recruiter) str(user['companyName']),
      if (_profile != null) fullName(_profile!),
      fullName(user),
      str(user['email']),
      'My workspace',
    ].firstWhere((value) => value.isNotEmpty);
    final photo = _profile?['photo'] ?? user['photo'];

    return Tooltip(
      message: 'Open my workspace',
      child: TextButton.icon(
        onPressed: _workspace,
        style: TextButton.styleFrom(foregroundColor: dark ? white : brown),
        icon: avatar(name, photo: photo, size: 34),
        label: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // LOAD JOBS

  Future<void> loadJobs() async {
    setState(() {
      loadingJobs = true;
      jobsError = '';
    });

    try {
      final result = await publicJobs(widget.api);

      if (!mounted) return;

      setState(() {
        jobs = result.items;
        jobsError = result.partial ? 'Some offers are unavailable.' : '';
        loadingJobs = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        jobs = [];
        jobsError = 'Could not load job offers.';
        loadingJobs = false;
      });
    }
  }

  // LOAD DEVELOPERS

  Future<void> loadDevelopers() async {
    setState(() {
      loadingDevelopers = true;
      developersError = '';
    });

    try {
      final result = await widget.api.list('/developers');

      if (!mounted) return;

      setState(() {
        developers = result
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
        loadingDevelopers = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        developersError = 'Impossible de charger les développeurs.';
        loadingDevelopers = false;
      });
    }
  }

  // SAFE VALUES

  String valueOf(dynamic value) {
    if (value == null) return '';
    return value.toString();
  }

  String jobValue(Map<String, dynamic> job, String key) {
    return valueOf(job[key]);
  }

  String developerName(Map<String, dynamic> developer) {
    final first = valueOf(developer['firstName']);
    final last = valueOf(developer['lastName']);

    final name = '$first $last'.trim();

    if (name.isEmpty) {
      return valueOf(developer['fullName']).isNotEmpty
          ? valueOf(developer['fullName'])
          : 'Développeur';
    }

    return name;
  }

  List<String> skillsOf(dynamic skills) {
    if (skills == null) return [];

    if (skills is List) {
      return skills.map((e) => e.toString()).toList();
    }

    if (skills is String && skills.isNotEmpty) {
      return skills.split(',');
    }

    return [];
  }

  // NAVIGATION

  void goToSection(GlobalKey key) {
    final targetContext = key.currentContext;

    if (targetContext == null) return;

    Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeInOut,
      alignment: 0.02,
    );
  }

  // MAIN SCREEN - RESPONSIVE

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth > 950;

        return Scaffold(
          backgroundColor: cream,
          bottomNavigationBar: signedIn
              ? SafeArea(
                  child: TextButton.icon(
                    onPressed: _workspace,
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Back to workspace'),
                  ),
                )
              : null,
          body: SafeArea(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isDesktop) _buildSidebar(),

                Expanded(
                  child: Column(
                    children: [
                      if (!isDesktop) _buildMobileHeader(),

                      Expanded(
                        child: SingleChildScrollView(
                          controller: _scrollController,
                          padding: EdgeInsets.symmetric(
                            horizontal: isDesktop ? 45 : pagePadding,
                            vertical: isMobile ? 8 : 10,
                          ),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: isDesktop ? 1400 : 680,
                              ),
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  _buildTopBar(isDesktop),
                                  const SizedBox(height: 15),
                                  _buildHero(isDesktop),
                                  SizedBox(height: isMobile ? 30 : 45),
                                  _buildJobsSection(),
                                  SizedBox(height: isMobile ? 30 : 45),
                                  _buildDevelopersSection(),
                                  SizedBox(height: isMobile ? 30 : 45),
                                  _buildCommunitySection(),
                                  SizedBox(height: isMobile ? 30 : 45),
                                  _buildAboutSection(),
                                  const SizedBox(height: 30),
                                  _buildFooter(),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // SIDEBAR

  Widget _buildSidebar() {
    return Container(
      width: 245,
      height: double.infinity,
      color: brown,
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 25,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 10, bottom: 45),
            child: _logo(light: true),
          ),
          _navItem(
            Icons.home_outlined,
            'Overview',
            () => goToSection(_overviewKey),
          ),
          _navItem(
            Icons.work_outline,
            'Jobs',
            () => goToSection(_jobsKey),
          ),
          _navItem(
            Icons.people_outline,
            'Developers',
            () => goToSection(_developersKey),
          ),
          const SizedBox(height: 20),
          _navItem(
            Icons.code,
            'For developers',
            () => goToSection(_developerSpaceKey),
          ),
          _navItem(
            Icons.business_outlined,
            'For organizations',
            () => goToSection(_organizationSpaceKey),
          ),
          const Spacer(),
          const Divider(color: Colors.white24),
          _navItem(
            Icons.info_outline,
            'About DevOnDeck',
            () => goToSection(_aboutKey),
          ),
          if (signedIn)
            _navItem(Icons.report_outlined, 'Send a complaint', _complain)
          else
            _navItem(Icons.login, 'Sign in', widget.onSignIn!),
        ],
      ),
    );
  }

  // NAVIGATION BUTTON WITH YELLOW HOVER

  Widget _navItem(
    IconData icon,
    String title,
    VoidCallback onTap,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: _HoverNavItem(
        icon: icon,
        title: title,
        onTap: onTap,
        brown: brown,
        white: white,
        yellow: yellow,
      ),
    );
  }

  // MOBILE HEADER

  Widget _buildMobileHeader() {
    return Container(
      color: brown,
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 8,
      ),
      child: Row(
        children: [
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: _logo(light: true),
            ),
          ),
          if (signedIn)
            Expanded(child: _accountButton(dark: true))
          else ...[
            const Spacer(),
            IconButton(
              onPressed: widget.onSignIn,
              icon: const Icon(Icons.login, color: white),
            ),
          ],
          PopupMenuButton<String>(
            icon: const Icon(Icons.menu, color: white, size: 28),
            color: cream,
            onSelected: (value) {
              switch (value) {
                case 'overview':
                  goToSection(_overviewKey);
                  break;
                case 'jobs':
                  goToSection(_jobsKey);
                  break;
                case 'developers':
                  goToSection(_developersKey);
                  break;
                case 'developerSpace':
                  goToSection(_developerSpaceKey);
                  break;
                case 'organizationSpace':
                  goToSection(_organizationSpaceKey);
                  break;
                case 'about':
                  goToSection(_aboutKey);
                  break;
                case 'signup':
                  widget.onSignUp?.call();
                  break;
                case 'complaint':
                  _complain();
                  break;
                case 'login':
                  widget.onSignIn!();
                  break;
              }
            },
            itemBuilder: (context) => [
              _menuItem('overview', 'Overview', Icons.home_outlined),
              _menuItem('jobs', 'Jobs', Icons.work_outline),
              _menuItem('developers', 'Developers', Icons.people_outline),
              _menuItem('developerSpace', 'For developers', Icons.code),
              _menuItem(
                'organizationSpace',
                'For organizations',
                Icons.business_outlined,
              ),
              _menuItem('about', 'About DevOnDeck', Icons.info_outline),
              if (signedIn)
                _menuItem('complaint', 'Send a complaint', Icons.report_outlined)
              else
                _menuItem('login', 'Sign in', Icons.login),
              if (widget.onSignUp != null)
                _menuItem('signup', 'Sign up', Icons.person_add_outlined),
            ],
          ),
        ],
      ),
    );
  }

  PopupMenuItem<String> _menuItem(
    String value,
    String title,
    IconData icon,
  ) {
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(icon, color: brown, size: 20),
          const SizedBox(width: 12),
          Flexible(child: Text(title, style: const TextStyle(color: brown))),
        ],
      ),
    );
  }

  // LOGO

  Widget _logo({bool light = false}) {
    return Text(
      'DevOnDeck',
      style: TextStyle(
        fontFamily: 'Georgia',
        fontSize: screenWidth < 360 ? 21 : 25,
        fontWeight: FontWeight.bold,
        color: light ? white : brown,
      ),
    );
  }

  // TOP BAR

  Widget _buildTopBar(bool isDesktop) {
    if (!isDesktop) return const SizedBox(height: 5);

    return SizedBox(
      height: 75,
      child: Row(
        children: [
          const Text(
            'Home  /  Overview',
            style: TextStyle(color: muted, fontSize: 13),
          ),
          const Spacer(),
          if (signedIn)
            Flexible(child: _accountButton())
          else ...[
            TextButton(
              onPressed: widget.onSignIn,
              child: const Text(
                'Sign in',
                style: TextStyle(
                  color: brown,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 10),
            ElevatedButton(
              onPressed: widget.onSignUp ?? widget.onSignIn,
              style: ElevatedButton.styleFrom(
                backgroundColor: brown,
                foregroundColor: yellow,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Get started'),
            ),
          ],
        ],
      ),
    );
  }

  // HERO

  Widget _buildHero(bool isDesktop) {
    return Container(
      key: _overviewKey,
      width: double.infinity,
      decoration: BoxDecoration(
        color: nightMode ? const Color(0xFF29374C) : blue,
        borderRadius: BorderRadius.circular(24),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.all(
              isDesktop ? 35 : isSmallPhone ? 14 : 20,
            ),
            child: isDesktop
                ? Row(
                    children: [
                      Expanded(flex: 11, child: _heroText()),
                      const SizedBox(width: 15),
                      Expanded(
                        flex: 9,
                        child: SizedBox(
                          height: 300,
                          child: VisitorDesk(),
                        ),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      _heroText(center: true),
                      const SizedBox(height: 20),
                      SizedBox(
                        height: isSmallPhone ? 180 : 210,
                        width: double.infinity,
                        child: VisitorDesk(),
                      ),
                    ],
                  ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: IconButton(
              onPressed: () {
                setState(() => nightMode = !nightMode);
              },
              style: IconButton.styleFrom(
                backgroundColor: white.withOpacity(0.75),
              ),
              icon: Icon(
                nightMode ? Icons.wb_sunny : Icons.nightlight_round,
                color: brown,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroText({bool center = false}) {
    final titleSize = screenWidth < 360
        ? 27.0
        : screenWidth < 600
            ? 32.0
            : 42.0;

    return Column(
      crossAxisAlignment:
          center ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        Text(
          'WELCOME TO DEVONDECK',
          textAlign: center ? TextAlign.center : TextAlign.left,
          style: TextStyle(
            color: nightMode ? yellow : muted,
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 18),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: 'Discover talent.\nFind ',
                style: TextStyle(color: nightMode ? white : brown),
              ),
              TextSpan(
                text: 'opportunities.',
                style: TextStyle(
                  color: nightMode ? yellow : brown,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
          textAlign: center ? TextAlign.center : TextAlign.left,
          style: TextStyle(
            fontFamily: 'Georgia',
            fontSize: titleSize,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'A space where developers meet opportunities. '
          'Discover talented people, explore job offers, '
          'and build your professional future.',
          textAlign: center ? TextAlign.center : TextAlign.left,
          style: TextStyle(
            color: nightMode ? white : brown,
            fontSize: screenWidth < 600 ? 13 : 15,
            height: 1.7,
          ),
        ),
        const SizedBox(height: 22),
        Wrap(
          alignment: center ? WrapAlignment.center : WrapAlignment.start,
          spacing: 10,
          runSpacing: 10,
          children: [
            ElevatedButton(
              onPressed: () => goToSection(_jobsKey),
              style: ElevatedButton.styleFrom(
                backgroundColor: brown,
                foregroundColor: yellow,
                padding: const EdgeInsets.symmetric(
                  horizontal: 17,
                  vertical: 14,
                ),
              ),
              child: const Text('Explore jobs'),
            ),
            OutlinedButton(
              onPressed: () => goToSection(_developersKey),
              style: OutlinedButton.styleFrom(
                foregroundColor: brown,
                backgroundColor:
                    nightMode ? white : Colors.transparent,
                side: const BorderSide(color: brown),
                padding: const EdgeInsets.symmetric(
                  horizontal: 17,
                  vertical: 14,
                ),
              ),
              child: const Text('Discover developers'),
            ),
          ],
        ),
      ],
    );
  }

  // SECTION TITLE

  Widget _sectionTitle(
    String eyebrow,
    String title, {
    String? description,
  }) {
    final titleSize = screenWidth < 360
        ? 25.0
        : screenWidth < 600
            ? 28.0
            : 32.0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            eyebrow.toUpperCase(),
            style: const TextStyle(
              color: muted,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: TextStyle(
              fontFamily: 'Georgia',
              color: brown,
              fontSize: titleSize,
            ),
          ),
          if (description != null) ...[
            const SizedBox(height: 10),
            Text(
              description,
              style: TextStyle(
                color: muted,
                fontSize: screenWidth < 600 ? 12 : 13,
                height: 1.7,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // JOBS SECTION

  Widget _buildJobsSection() {
    final filteredJobs = jobs.where((job) {
      final query = jobSearch.toLowerCase();

      final searchable = [
        jobValue(job, 'title'),
        jobValue(job, 'description'),
        jobValue(job, 'location'),
        jobValue(job, 'companyName'),
        jobValue(job, 'contractType'),
        skillsOf(job['requiredSkills']).join(' '),
      ].join(' ').toLowerCase();

      return searchable.contains(query);
    }).toList();

    return Container(
      key: _jobsKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            'Career opportunities',
            'Explore job offers',
            description:
                'Find opportunities that match your skills and ambitions.',
          ),
          _searchBox(
            hint: 'Search jobs, skills, companies or locations...',
            onChanged: (value) => setState(() => jobSearch = value),
          ),
          const SizedBox(height: 15),
          if (!loadingJobs && jobsError.isNotEmpty && jobs.isNotEmpty)
            TextButton(onPressed: loadJobs, child: Text('$jobsError Retry')),
          if (loadingJobs)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(30),
                child: CircularProgressIndicator(color: brown),
              ),
            )
          else if (jobsError.isNotEmpty && jobs.isEmpty)
            _errorWidget(jobsError, loadJobs)
          else if (filteredJobs.isEmpty)
            _emptyWidget(
              'No job offers found',
              'Try changing your search.',
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth > 850 ? 2 : 1;

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filteredJobs.length,
                  gridDelegate:
                      SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 15,
                    mainAxisSpacing: 15,
                    mainAxisExtent: constraints.maxWidth < 360
                        ? 370
                        : constraints.maxWidth < 600
                            ? 350
                            : 300,
                  ),
                  itemBuilder: (context, index) =>
                      _jobCard(filteredJobs[index]),
                );
              },
            ),
        ],
      ),
    );
  }

  // SEARCH BOX

  Widget _searchBox({
    required String hint,
    required ValueChanged<String> onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: white,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          const Icon(Icons.search, color: muted, size: 23),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              onChanged: onChanged,
              style: const TextStyle(color: brown, fontSize: 14),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(color: muted, fontSize: 12),
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // JOB CARD

  Widget _jobCard(Map<String, dynamic> job) {
    final title = jobValue(job, 'title');
    final company = jobValue(job, 'companyName');
    final contract = jobValue(job, 'contractType');
    final description = jobValue(job, 'description');
    final location = jobValue(job, 'location');
    final skills = skillsOf(job['requiredSkills']);

    return Container(
      padding: EdgeInsets.all(screenWidth < 600 ? 14 : 20),
      decoration: BoxDecoration(
        color: white,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: blue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    company.isNotEmpty
                        ? company[0].toUpperCase()
                        : 'D',
                    style: const TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: 22,
                      color: brown,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title.isEmpty ? 'Job offer' : title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: brown,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      company,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              if (contract.isNotEmpty) ...[
                const SizedBox(width: 5),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: yellow,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      contract,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 9, color: brown),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Expanded(
            child: Text(
              description.isEmpty
                  ? 'Discover this opportunity and learn more about the position.'
                  : description,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: muted,
                fontSize: 12,
                height: 1.6,
              ),
            ),
          ),
          if (location.isNotEmpty) ...[
            Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  color: muted,
                  size: 15,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    location,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: muted, fontSize: 11),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: skills.take(4).map(_skillTag).toList(),
          ),
          const SizedBox(height: 5),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => _showJobDetails(job),
              child: const Text(
                'View offer  →',
                style: TextStyle(
                  color: brown,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // SKILL TAG

  Widget _skillTag(String skill) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFEFE7DD),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        skill.trim(),
        style: const TextStyle(color: brown, fontSize: 10),
      ),
    );
  }

  // JOB DETAILS

  void _showJobDetails(Map<String, dynamic> job) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        final skills = skillsOf(job['requiredSkills']);

        return Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 20,
          ),
          backgroundColor: cream,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 650,
              maxHeight: MediaQuery.of(dialogContext).size.height * 0.85,
            ),
            child: SingleChildScrollView(
              padding: EdgeInsets.all(
                MediaQuery.of(dialogContext).size.width < 600 ? 16 : 28,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Align(
                    alignment: Alignment.topRight,
                    child: IconButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      icon: const Icon(Icons.close, color: brown),
                    ),
                  ),
                  const Text(
                    'JOB OPPORTUNITY',
                    style: TextStyle(
                      color: muted,
                      fontSize: 11,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Text(
                    jobValue(job, 'title'),
                    style: TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: screenWidth < 600 ? 23 : 30,
                      color: brown,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    jobValue(job, 'companyName'),
                    style: const TextStyle(color: muted, fontSize: 14),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (jobValue(job, 'contractType').isNotEmpty)
                        _detailTag(jobValue(job, 'contractType')),
                      if (jobValue(job, 'location').isNotEmpty)
                        _detailTag(jobValue(job, 'location')),
                    ],
                  ),
                  const Divider(height: 35, color: border),
                  Text(
                    'About the position',
                    style: TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: screenWidth < 600 ? 20 : 23,
                      color: brown,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    jobValue(job, 'description'),
                    style: const TextStyle(
                      color: muted,
                      fontSize: 13,
                      height: 1.8,
                    ),
                  ),
                  if (skills.isNotEmpty) ...[
                    const SizedBox(height: 25),
                    const Text(
                      'Required skills',
                      style: TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 23,
                        color: brown,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: skills.map(_skillTag).toList(),
                    ),
                  ],
                  if (!recruiter)
                    Container(
                      margin: const EdgeInsets.only(top: 25),
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: blue,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Interested in this opportunity?',
                            style: TextStyle(
                              fontFamily: 'Georgia',
                              fontSize: screenWidth < 600 ? 19 : 22,
                              color: brown,
                            ),
                          ),
                          if (!signedIn) ...[
                            const SizedBox(height: 10),
                            const Text(
                              'Sign in to your account to continue with your application.',
                              style: TextStyle(
                                color: brown,
                                fontSize: 13,
                                height: 1.6,
                              ),
                            ),
                          ],
                          const SizedBox(height: 15),
                          ElevatedButton(
                            onPressed: () {
                              Navigator.pop(dialogContext);
                              if (signedIn) {
                                applyForJob(
                                  context,
                                  widget.api,
                                  job,
                                  isOffer: job['source'] != 'job',
                                );
                              } else {
                                if (widget.onApply != null) {
                                  widget.onApply!(job);
                                } else {
                                  widget.onSignIn!();
                                }
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: brown,
                              foregroundColor: yellow,
                            ),
                            child: const Text('Apply now'),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _detailTag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: yellow,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: const TextStyle(color: brown, fontSize: 12),
      ),
    );
  }

  // DEVELOPERS SECTION

  Widget _buildDevelopersSection() {
    final filteredDevelopers = developers.where((developer) {
      final query = developerSearch.toLowerCase();

      final searchable = [
        developerName(developer),
        valueOf(developer['biography']),
        valueOf(developer['education']),
        skillsOf(developer['skills']).join(' '),
        skillsOf(developer['featuredLanguages']).join(' '),
        skillsOf(developer['frameworks']).join(' '),
      ].join(' ').toLowerCase();

      return searchable.contains(query);
    }).toList();

    return Container(
      key: _developersKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(
            'Meet the community',
            'Discover developers',
            description:
                'Explore talented developers and discover their skills and experience.',
          ),
          _searchBox(
            hint: 'Search developers or skills...',
            onChanged: (value) =>
                setState(() => developerSearch = value),
          ),
          const SizedBox(height: 20),
          if (loadingDevelopers)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(30),
                child: CircularProgressIndicator(color: brown),
              ),
            )
          else if (developersError.isNotEmpty)
            _errorWidget(developersError, loadDevelopers)
          else if (filteredDevelopers.isEmpty)
            _emptyWidget('No developers found', 'Try another search.')
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth > 850
                    ? 3
                    : constraints.maxWidth > 550
                        ? 2
                        : 1;

                const spacing = 15.0;
                final cardWidth =
                    (constraints.maxWidth - spacing * (columns - 1)) / columns;

                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: [
                    for (final developer in filteredDevelopers)
                      SizedBox(
                        width: cardWidth,
                        child: _developerCard(developer),
                      ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  // DEVELOPER CARD

  Widget _developerCard(Map<String, dynamic> developer) {
    final name = developerName(developer);

    final skills = [
      ...skillsOf(developer['skills']),
      ...skillsOf(developer['featuredLanguages']),
      ...skillsOf(developer['frameworks']),
    ];

    final biography = valueOf(developer['biography']);
    final photo = valueOf(developer['photo']);

    return Container(
      padding: EdgeInsets.all(screenWidth < 600 ? 14 : 18),
      decoration: BoxDecoration(
        color: white,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor: yellow,
                backgroundImage:
                    photo.isNotEmpty ? NetworkImage(photo) : null,
                child: photo.isEmpty
                    ? Text(
                        name.isNotEmpty ? name[0].toUpperCase() : 'D',
                        style: const TextStyle(
                          color: brown,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: brown,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      valueOf(developer['education']),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Text(
            biography.isEmpty
                ? 'Developer profile. Discover skills and experience.'
                : biography,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: muted,
              fontSize: 12,
              height: 1.6,
            ),
          ),
          if (skills.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: skills.take(4).map(_skillTag).toList(),
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: signedIn
                  ? () => openDeveloperProfile(
                      context,
                      widget.api,
                      developer['id'],
                      viewer: widget.user,
                    )
                  : widget.onSignIn,
              style: OutlinedButton.styleFrom(
                foregroundColor: brown,
                side: const BorderSide(color: border),
              ),
              child: const Text('View full profile'),
            ),
          ),
        ],
      ),
    );
  }

  // COMMUNITY SECTIONS

  Widget _buildCommunitySection() {
    final padding = screenWidth < 600 ? 20.0 : 28.0;

    return Column(
      children: [
        Container(
          key: _developerSpaceKey,
          width: double.infinity,
          padding: EdgeInsets.all(padding),
          decoration: BoxDecoration(
            color: blue,
            borderRadius: BorderRadius.circular(20),
          ),
          child: _communityContent(
            icon: Icons.code,
            title: 'For developers',
            description:
                'Showcase your skills, build your professional profile, '
                'and discover opportunities that match your ambitions.',
            developer: true,
            buttonText: 'Create developer account',
          ),
        ),
        const SizedBox(height: 18),
        Container(
          key: _organizationSpaceKey,
          width: double.infinity,
          padding: EdgeInsets.all(padding),
          decoration: BoxDecoration(
            color: yellow,
            borderRadius: BorderRadius.circular(20),
          ),
          child: _communityContent(
            icon: Icons.business_outlined,
            title: 'For organizations',
            description:
                'Find talented developers, publish job offers, '
                'and connect with people who can help your organization grow.',
            developer: false,
            buttonText: 'Create organization account',
          ),
        ),
      ],
    );
  }

  Widget _communityContent({
    required bool developer,
    required IconData icon,
    required String title,
    required String description,
    required String buttonText,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: brown, size: 30),
        const SizedBox(height: 15),
        Text(
          title,
          style: TextStyle(
            fontFamily: 'Georgia',
            fontSize: screenWidth < 600 ? 25 : 29,
            color: brown,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          description,
          style: const TextStyle(
            color: brown,
            fontSize: 14,
            height: 1.7,
          ),
        ),
        if (!signedIn) ...[
          const SizedBox(height: 20),
          SizedBox(
            width: screenWidth < 360 ? double.infinity : null,
            child: ElevatedButton(
              onPressed: widget.onSignUp == null
                  ? widget.onSignIn
                  : () => widget.onSignUp!(developer: developer),
              style: ElevatedButton.styleFrom(
                backgroundColor: brown,
                foregroundColor: yellow,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                buttonText,
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ],
    );
  }

  // ABOUT SECTION

  Widget _buildAboutSection() {
    return Container(
      key: _aboutKey,
      padding: const EdgeInsets.symmetric(vertical: 15),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 700;

          return isWide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 2, child: _aboutIntroduction()),
                    const SizedBox(width: 35),
                    Expanded(flex: 3, child: _faqList()),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _aboutIntroduction(),
                    const SizedBox(height: 25),
                    _faqList(),
                  ],
                );
        },
      ),
    );
  }

  Widget _aboutIntroduction() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'GET TO KNOW US',
          style: TextStyle(
            color: muted,
            fontSize: 10,
            letterSpacing: 1.5,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'About DevOnDeck',
          style: TextStyle(
            fontFamily: 'Georgia',
            color: brown,
            fontSize: screenWidth < 600 ? 28 : 34,
          ),
        ),
        const SizedBox(height: 15),
        const Text(
          'DevOnDeck connects developers with organizations '
          'and helps everyone find the right professional opportunities.',
          style: TextStyle(
            color: muted,
            fontSize: 14,
            height: 1.8,
          ),
        ),
      ],
    );
  }

  // FAQ

  Widget _faqList() {
    return Column(
      children: [
        _faqItem(
          'What is DevOnDeck?',
          'DevOnDeck is a platform that connects developers '
          'with organizations looking for technical talent.',
        ),
        _faqItem(
          'Who can use DevOnDeck?',
          'Developers can create profiles and explore opportunities. '
          'Organizations can discover talent and publish job offers.',
        ),
        _faqItem(
          'How can I apply for an offer?',
          signedIn
              ? 'Developers can select Apply now in the job details.'
              : 'You can explore public job offers. Sign in to your account '
                'to continue with the application process.',
        ),
        _faqItem(
          'How can organizations find developers?',
          'Organizations can explore developer profiles and discover '
          'people with skills that match their needs.',
        ),
      ],
    );
  }

  Widget _faqItem(String question, String answer) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 17),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question,
            style: const TextStyle(
              color: brown,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            answer,
            style: const TextStyle(
              color: muted,
              fontSize: 13,
              height: 1.7,
            ),
          ),
        ],
      ),
    );
  }

  // EMPTY STATE

  Widget _emptyWidget(String title, String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: white,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        children: [
          const Icon(Icons.search_off, color: muted, size: 35),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Georgia',
              fontSize: screenWidth < 600 ? 20 : 23,
              color: brown,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted, fontSize: 13),
          ),
        ],
      ),
    );
  }

  // ERROR STATE

  Widget _errorWidget(String message, VoidCallback retry) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: white,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: retry,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  // FOOTER

  Widget _buildFooter() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 25),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: border)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 15,
        runSpacing: 12,
        children: [
          _logo(),
          const Text(
            '© 2026 DevOnDeck. All rights reserved.',
            style: TextStyle(color: muted, fontSize: 12),
          ),
          TextButton.icon(
            onPressed: () => goToSection(_overviewKey),
            icon: const Icon(
              Icons.arrow_upward,
              size: 15,
              color: brown,
            ),
            label: const Text(
              'Back to top',
              style: TextStyle(color: brown, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

// HOVER NAVIGATION ITEM

class _HoverNavItem extends StatefulWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color brown;
  final Color white;
  final Color yellow;

  const _HoverNavItem({
    required this.icon,
    required this.title,
    required this.onTap,
    required this.brown,
    required this.white,
    required this.yellow,
  });

  @override
  State<_HoverNavItem> createState() => _HoverNavItemState();
}

class _HoverNavItemState extends State<_HoverNavItem> {
  bool isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) {
        setState(() {
          isHovered = true;
        });
      },
      onExit: (_) {
        setState(() {
          isHovered = false;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: isHovered ? widget.yellow : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
        ),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(11),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 13,
              vertical: 14,
            ),
            child: Row(
              children: [
                Icon(
                  widget.icon,
                  color: isHovered ? widget.brown : widget.white,
                  size: 20,
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Text(
                    widget.title,
                    style: TextStyle(
                      color: isHovered ? widget.brown : widget.white,
                      fontSize: 14,
                      fontWeight: isHovered
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
