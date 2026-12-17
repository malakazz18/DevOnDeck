import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// The callback is supplied only after the backend registration contract is known.
typedef RegisterAccount = Future<void> Function(Map<String, dynamic> values);

class SignUp extends StatelessWidget {
  final RegisterAccount? onRegister;
  const SignUp({super.key, this.onRegister});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF3EAD7),
    appBar: AppBar(
      backgroundColor: const Color(0xFFF3EAD7),
      title: const Text('DevOnDeck'),
    ),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Create your account',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF414B37),
                  ),
                ),
                const SizedBox(height: 8),
                const Text('Choose how you want to join DevOnDeck.'),
                const SizedBox(height: 28),
                for (final developer in [true, false]) ...[
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: developer
                          ? const Color(0xFF414B37)
                          : const Color(0xFF68452F),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.all(22),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => _SignUpForm(
                          developer: developer,
                          onRegister: onRegister,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          developer
                              ? Icons.code
                              : Icons.business_center_outlined,
                          size: 32,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                developer
                                    ? "I'm a Developer"
                                    : "I'm a Recruiter",
                                style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                developer
                                    ? 'Showcase your skills and find opportunities.'
                                    : 'Find the right talent for your company.',
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Already have an account? Sign In'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

const _skillGroups = <String, List<String>>{
  'Programming languages': [
    'Python',
    'Java',
    'JavaScript',
    'TypeScript',
    'C',
    'C++',
    'C#',
    'PHP',
    'Dart',
    'Kotlin',
    'Swift',
    'R',
    'Go',
    'Rust',
    'Ruby',
    'SQL',
    'VB.NET',
    'Scala',
    'MATLAB',
    'Bash',
    'PowerShell',
    'Assembly',
    'Objective-C',
    'Perl',
    'Lua',
    'Julia',
    'COBOL',
    'Elixir',
  ],
  'Frontend': [
    'HTML',
    'CSS',
    'React',
    'Angular',
    'Vue.js',
    'Next.js',
    'Svelte',
    'Bootstrap',
    'Tailwind CSS',
  ],
  'Backend': [
    'Spring Boot',
    'Node.js',
    'Express.js',
    'Django',
    'Flask',
    'FastAPI',
    'Laravel',
    'ASP.NET',
    'REST API',
    'GraphQL',
    'Microservices',
  ],
  'Mobile': [
    'Flutter',
    'React Native',
    'Android',
    'iOS',
    'Jetpack Compose',
    'SwiftUI',
  ],
  'Databases': [
    'MySQL',
    'PostgreSQL',
    'Oracle',
    'MongoDB',
    'SQL Server',
    'MariaDB',
    'Firebase',
    'Redis',
    'SQLite',
  ],
  'Data, BI and AI': [
    'Power BI',
    'Tableau',
    'Excel',
    'KNIME',
    'Machine Learning',
    'Deep Learning',
    'Data Science',
    'Big Data',
    'Hadoop',
    'Spark',
    'ETL',
    'Pandas',
    'PyTorch',
    'TensorFlow',
    'Data Warehousing',
    'dbt',
    'Airflow',
    'DAX',
  ],
  'DevOps and Cloud': [
    'Git',
    'GitHub',
    'GitLab',
    'Docker',
    'Kubernetes',
    'AWS',
    'Azure',
    'Google Cloud',
    'Jenkins',
    'Linux',
    'CI/CD',
    'Terraform',
    'Ansible',
  ],
  'Other technologies': [
    'Cybersecurity',
    'Networking',
    'Figma',
    'UI/UX',
    'Software Testing',
    'Selenium',
    'Postman',
    'Scrum',
    'Agile',
    'Other',
  ],
};

class _SignUpForm extends StatefulWidget {
  final bool developer;
  final RegisterAccount? onRegister;
  const _SignUpForm({required this.developer, this.onRegister});

  @override
  State<_SignUpForm> createState() => _SignUpFormState();
}

class _SignUpFormState extends State<_SignUpForm> {
  final _form = GlobalKey<FormState>();
  final firstName = TextEditingController();
  final lastName = TextEditingController();
  final company = TextEditingController();
  final phone = TextEditingController();
  final customCode = TextEditingController();
  final github = TextEditingController();
  final portfolio = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirmation = TextEditingController();
  final otherSkill = TextEditingController();
  String countryCode = '+216';
  List<String> skills = [];
  bool hidePassword = true, hideConfirmation = true, busy = false;

  Color get primary =>
      widget.developer ? const Color(0xFF728065) : const Color(0xFFC99163);
  Color get dark =>
      widget.developer ? const Color(0xFF414B37) : const Color(0xFF68452F);
  Color get background =>
      widget.developer ? const Color(0xFFF3EAD7) : const Color(0xFFF1DCA7);
  Color get border =>
      widget.developer ? const Color(0xFF9B9B7A) : const Color(0xFFD9AE94);

  List<bool> get passwordRules => [
    password.text.length >= 8,
    RegExp(r'[A-Z]').hasMatch(password.text),
    RegExp(r'[0-9]').hasMatch(password.text),
    RegExp(r'[^a-zA-Z0-9\s]').hasMatch(password.text),
  ];

  @override
  void dispose() {
    for (final controller in [
      firstName,
      lastName,
      company,
      phone,
      customCode,
      github,
      portfolio,
      email,
      password,
      confirmation,
      otherSkill,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  String? requiredValue(String? value) =>
      (value ?? '').trim().isEmpty ? 'This field is required.' : null;

  String? validateUrl(String? value, {bool git = false}) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return null;
    final url = Uri.tryParse(text);
    if (url == null ||
        !['http', 'https'].contains(url.scheme) ||
        url.host.isEmpty) {
      return 'Enter a valid URL (https://...).';
    }
    if (git &&
        (!['github.com', 'www.github.com'].contains(url.host.toLowerCase()) ||
            url.pathSegments.where((s) => s.isNotEmpty).isEmpty)) {
      return 'Enter a valid GitHub profile or repository URL.';
    }
    return null;
  }

  String get dialCode =>
      countryCode == 'Other' ? customCode.text.trim() : countryCode;

  String? validatePhone(String? value) {
    final number = (value ?? '').trim();
    if (!RegExp(r'^\+[1-9][0-9]{0,2}$').hasMatch(dialCode)) {
      return 'Enter a valid country code.';
    }
    if (dialCode == '+216' && !RegExp(r'^[0-9]{8}$').hasMatch(number)) {
      return 'Enter 8 digits for Tunisia.';
    }
    if (!RegExp(r'^\+[1-9][0-9]{6,14}$').hasMatch('$dialCode$number')) {
      return 'Enter a valid international phone number.';
    }
    return null;
  }

  InputDecoration decoration(String label, IconData icon, {Widget? suffix}) =>
      InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: dark),
        suffixIcon: suffix,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: dark, width: 2),
        ),
      );

  Widget field(
    TextEditingController controller,
    String label,
    IconData icon, {
    String? Function(String?)? validator,
    TextInputType? keyboard,
    bool obscure = false,
    Widget? suffix,
    List<TextInputFormatter>? formatters,
    ValueChanged<String>? changed,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      controller: controller,
      decoration: decoration(label, icon, suffix: suffix),
      validator: validator,
      keyboardType: keyboard,
      obscureText: obscure,
      autocorrect: false,
      enableSuggestions: !obscure,
      inputFormatters: formatters,
      onChanged: changed,
    ),
  );

  Future<List<String>?> chooseSkills() async {
    final draft = skills.toSet();
    String search = '';
    return showDialog<List<String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Technical skills'),
          content: SizedBox(
            width: 380,
            height: 420,
            child: Column(
              children: [
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search a technology',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (value) =>
                      update(() => search = value.toLowerCase().trim()),
                ),
                Expanded(
                  child: ListView(
                    children: [
                      for (final group in _skillGroups.entries)
                        if (group.value.any(
                          (skill) => skill.toLowerCase().contains(search),
                        )) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 14, bottom: 4),
                            child: Text(
                              group.key,
                              style: TextStyle(
                                color: dark,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          for (final skill in group.value.where(
                            (skill) => skill.toLowerCase().contains(search),
                          ))
                            CheckboxListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              activeColor: dark,
                              title: Text(skill),
                              value: draft.contains(skill),
                              onChanged: (checked) => update(() {
                                if (checked == true) {
                                  draft.add(skill);
                                } else {
                                  draft.remove(skill);
                                }
                              }),
                            ),
                        ],
                      if (!_skillGroups.values
                          .expand((v) => v)
                          .any((s) => s.toLowerCase().contains(search)))
                        const Padding(
                          padding: EdgeInsets.all(12),
                          child: Text(
                            'No results. Search for Other to add a skill.',
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: dark,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, draft.toList()),
              child: Text('Confirm (${draft.length})'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> submit() async {
    if (busy || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    // Local field names only. Map these to the actual Spring Boot DTO later.
    final values = <String, dynamic>{
      'role': widget.developer ? 'DEVELOPER' : 'RECRUITER',
      if (widget.developer) ...{
        'firstName': firstName.text.trim(),
        'lastName': lastName.text.trim(),
        'github': github.text.trim(),
        'portfolio': portfolio.text.trim(),
        'skills': [
          for (final skill in skills)
            if (skill != 'Other') skill,
          if (skills.contains('Other')) otherSkill.text.trim(),
        ],
      } else
        'companyName': company.text.trim(),
      'phone': '$dialCode${phone.text.trim()}',
      'email': email.text.trim(),
      'password': password.text,
    };
    if (widget.onRegister == null) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Form validation successful'),
          content: const Text(
            'Your inputs are valid. Registration is not connected to the server yet. No account has been created.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }
    setState(() => busy = true);
    try {
      await widget.onRegister!(values);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Account created'),
          content: const Text('You can now sign in.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (error) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Registration failed'),
          content: Text(error.toString()),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(
      context,
    ).copyWith(colorScheme: ColorScheme.fromSeed(seedColor: primary)),
    child: Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: dark,
        title: const Text('DevOnDeck'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: dark,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(
                          widget.developer
                              ? Icons.code
                              : Icons.business_center_outlined,
                          color: Colors.white,
                          size: 38,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      widget.developer
                          ? 'Join as a Developer'
                          : 'Join as a Recruiter',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: dark,
                        fontSize: 27,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Create your DevOnDeck account',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    if (widget.developer) ...[
                      field(
                        firstName,
                        'First name *',
                        Icons.person_outline,
                        validator: requiredValue,
                      ),
                      field(
                        lastName,
                        'Last name *',
                        Icons.person_outline,
                        validator: requiredValue,
                      ),
                    ] else
                      field(
                        company,
                        'Company name *',
                        Icons.business_outlined,
                        validator: requiredValue,
                      ),
                    DropdownButtonFormField<String>(
                      initialValue: countryCode,
                      isExpanded: true,
                      decoration: decoration('Country code *', Icons.public),
                      items:
                          const {
                                '+216': 'Tunisia (+216)',
                                '+213': 'Algeria (+213)',
                                '+212': 'Morocco (+212)',
                                '+20': 'Egypt (+20)',
                                '+33': 'France (+33)',
                                '+49': 'Germany (+49)',
                                '+34': 'Spain (+34)',
                                '+39': 'Italy (+39)',
                                '+44': 'United Kingdom (+44)',
                                '+1': 'USA / Canada (+1)',
                                '+971': 'UAE (+971)',
                                '+966': 'Saudi Arabia (+966)',
                                'Other': 'Other country',
                              }.entries
                              .map(
                                (entry) => DropdownMenuItem(
                                  value: entry.key,
                                  child: Text(entry.value),
                                ),
                              )
                              .toList(),
                      onChanged: (value) =>
                          setState(() => countryCode = value ?? '+216'),
                    ),
                    const SizedBox(height: 14),
                    if (countryCode == 'Other')
                      field(
                        customCode,
                        'Country calling code (e.g. +32) *',
                        Icons.add,
                        keyboard: TextInputType.phone,
                        validator: (v) =>
                            RegExp(
                              r'^\+[1-9][0-9]{0,2}$',
                            ).hasMatch((v ?? '').trim())
                            ? null
                            : 'Enter a valid country code.',
                      ),
                    field(
                      phone,
                      'Phone number *',
                      Icons.phone_outlined,
                      keyboard: TextInputType.phone,
                      formatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: validatePhone,
                    ),
                    if (widget.developer) ...[
                      FormField<List<String>>(
                        initialValue: skills,
                        validator: (value) => value == null || value.isEmpty
                            ? 'Select at least one technical skill.'
                            : null,
                        builder: (state) => Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: dark,
                                side: BorderSide(
                                  color: state.hasError
                                      ? Theme.of(context).colorScheme.error
                                      : border,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.all(16),
                              ),
                              onPressed: () async {
                                final result = await chooseSkills();
                                if (result != null && mounted) {
                                  setState(() => skills = result);
                                  state.didChange(result);
                                }
                              },
                              child: Row(
                                children: [
                                  const Icon(Icons.code),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      skills.isEmpty
                                          ? 'Technical skills *'
                                          : '${skills.length} skills selected',
                                    ),
                                  ),
                                  const Icon(Icons.expand_more),
                                ],
                              ),
                            ),
                            if (state.hasError)
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: 6,
                                  left: 12,
                                ),
                                child: Text(
                                  state.errorText!,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            if (skills.isNotEmpty)
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  for (final skill in skills)
                                    InputChip(
                                      label: Text(
                                        skill,
                                        style: TextStyle(color: dark),
                                      ),
                                      backgroundColor: Colors.white,
                                      deleteIconColor: dark,
                                      onDeleted: () {
                                        setState(
                                          () => skills = skills
                                              .where((s) => s != skill)
                                              .toList(),
                                        );
                                        state.didChange(skills);
                                      },
                                    ),
                                ],
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (skills.contains('Other'))
                        field(
                          otherSkill,
                          'Other technical skill *',
                          Icons.code,
                          validator: requiredValue,
                        ),
                      field(
                        github,
                        'GitHub URL',
                        Icons.link,
                        keyboard: TextInputType.url,
                        validator: (value) => validateUrl(value, git: true),
                      ),
                      field(
                        portfolio,
                        'Portfolio URL',
                        Icons.language,
                        keyboard: TextInputType.url,
                        validator: (value) => validateUrl(value),
                      ),
                    ],
                    field(
                      email,
                      widget.developer ? 'Email address *' : 'Company email *',
                      Icons.mail_outline,
                      keyboard: TextInputType.emailAddress,
                      validator: (value) =>
                          RegExp(
                            r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                          ).hasMatch((value ?? '').trim())
                          ? null
                          : 'Enter a valid email address.',
                    ),
                    field(
                      password,
                      'Password *',
                      Icons.lock_outline,
                      obscure: hidePassword,
                      suffix: IconButton(
                        tooltip: hidePassword
                            ? 'Show password'
                            : 'Hide password',
                        icon: Icon(
                          hidePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () =>
                            setState(() => hidePassword = !hidePassword),
                      ),
                      validator: (_) => passwordRules.every((rule) => rule)
                          ? null
                          : 'Meet all password requirements.',
                      changed: (_) => setState(() {}),
                    ),
                    for (var index = 0; index < 4; index++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Icon(
                              passwordRules[index]
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                              size: 17,
                              color: dark,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                [
                                  'At least 8 characters',
                                  'One uppercase letter',
                                  'One number',
                                  'One special character',
                                ][index],
                                style: TextStyle(color: dark, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 12),
                    field(
                      confirmation,
                      'Confirm password *',
                      Icons.lock_outline,
                      obscure: hideConfirmation,
                      suffix: IconButton(
                        tooltip: hideConfirmation
                            ? 'Show password'
                            : 'Hide password',
                        icon: Icon(
                          hideConfirmation
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () => setState(
                          () => hideConfirmation = !hideConfirmation,
                        ),
                      ),
                      validator: (value) =>
                          value != null &&
                              value.isNotEmpty &&
                              value == password.text
                          ? null
                          : 'Passwords do not match.',
                    ),
                    const SizedBox(height: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: dark,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(54),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: busy ? null : submit,
                      child: Text(
                        busy ? 'Creating account...' : 'Create account',
                      ),
                    ),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => Navigator.of(
                              context,
                            ).popUntil((route) => route.isFirst),
                      child: Text(
                        'Already have an account? Sign In',
                        style: TextStyle(color: dark),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
