
import 'package:flutter/material.dart';
import 'api.dart';
import 'ui.dart';

class SignIn extends StatefulWidget {
  final Api api;
  final ValueChanged<Json> onLogin;

  final VoidCallback onSignUp;

  const SignIn(this.api, this.onLogin, {required this.onSignUp, super.key});

  @override
  State<SignIn> createState() => _SignInState();
}

class _SignInState extends State<SignIn> {
  final email = TextEditingController();
  final password = TextEditingController();

  String error = '';
  bool busy = false;
  bool hidden = true;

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
      final user = await widget.api.request(
        '/auth/signin',
        method: 'POST',
        data: {
          'email': email.text.trim(),
          'password': password.text,
        },
      ) as Json;

      final role = user['role'];

      if (role != 'DEVELOPER' && role != 'RECRUITER' && role != 'ADMIN') {
        await widget.api.request('/auth/logout', method: 'POST');
        throw const ApiError('Unsupported account type.');
      }

      if (mounted) {
        widget.onLogin(user);
      }
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: sky,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: pad,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: panel([
                const Row(
                  children: [
                    BackButton(),
                    Flexible(
                      child: FittedBox(fit: BoxFit.scaleDown, child: Logo()),
                    ),
                  ],
                ),
                const SizedBox(height: 38),

                Text(
                  'Welcome back.',
                  style: titleStyle.copyWith(fontSize: 34),
                ),

                const Text(
                  'Sign in to your DevOnDeck workspace.',
                ),

                const SizedBox(height: 24),

                TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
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
                      onPressed: () {
                        setState(() => hidden = !hidden);
                      },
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
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],

                gap,

                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: busy ? null : submit,
                    child: Text(
                      busy ? 'Signing in…' : 'Sign in',
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text("Don't have an account yet?"),
                      TextButton(
                        onPressed: busy ? null : widget.onSignUp,
                        child: const Text('Sign up'),
                      ),
                    ],
                  ),
                ),
              ], color: paper),
            ),
          ),
        ),
      ),
    );
  }
}
