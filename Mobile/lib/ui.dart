import 'dart:convert';
import 'package:flutter/material.dart';
import 'api.dart';

const ink = Color(0xff432f2e),
    butter = Color(0xfffeefb8),
    sky = Color(0xffc4dae8),
    paper = Color(0xfff7f2e7),
    card = Color(0xfffffdf7),
    muted = Color(0xff77635e);
const titleStyle = TextStyle(
  fontFamily: 'serif',
  fontWeight: FontWeight.w700,
  fontSize: 24,
  color: ink,
);
const pad = EdgeInsets.fromLTRB(18, 14, 18, 28);
const gap = SizedBox(height: 14);
const radius = BorderRadius.all(Radius.circular(18));

ThemeData get appTheme => ThemeData(
  useMaterial3: true,
  scaffoldBackgroundColor: paper,
  colorScheme: ColorScheme.fromSeed(
    seedColor: ink,
    primary: ink,
    onPrimary: butter,
    surface: card,
    onSurface: ink,
    secondaryContainer: butter,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: paper,
    foregroundColor: ink,
    surfaceTintColor: Colors.transparent,
    titleTextStyle: titleStyle,
  ),
  navigationBarTheme: const NavigationBarThemeData(
    backgroundColor: card,
    indicatorColor: sky,
    height: 72,
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: card,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    alignLabelWithHint: true,
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(48, 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  ),
);

class Logo extends StatelessWidget {
  const Logo({super.key});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Transform.rotate(
        angle: -.14,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final color in [sky, butter, ink])
              Container(
                width: 23,
                height: 7,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(2),
                  border: Border.all(color: ink.withAlpha(45)),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(width: 9),
      const Text.rich(
        TextSpan(
          text: 'Dev',
          style: titleStyle,
          children: [
            TextSpan(
              text: 'On',
              style: TextStyle(
                fontWeight: FontWeight.normal,
                fontStyle: FontStyle.italic,
              ),
            ),
            TextSpan(text: 'Deck'),
          ],
        ),
      ),
    ],
  );
}

String fullName(Json user) =>
    [user['firstName'], user['lastName']].whereType<String>().join(' ').trim();
String str(dynamic v) => v?.toString().trim() ?? '';
List<String> words(String s) =>
    s.split(',').map((x) => x.trim()).where((x) => x.isNotEmpty).toList();
List<String> tags(Json p) => <String>{
  for (final k in [
    'featuredLanguages',
    'otherLanguages',
    'frameworks',
    'libraries',
  ])
    ...List<String>.from(p[k] ?? []),
  ...words(str(p['skills'])),
}.toList();

Widget avatar(String name, {String? photo, double size = 46}) {
  final initials = name
      .split(RegExp(r'\s+'))
      .where((s) => s.isNotEmpty)
      .take(2)
      .map((s) => s.characters.first)
      .join()
      .toUpperCase();
  final fallback = CircleAvatar(
    radius: size / 2,
    backgroundColor: sky,
    foregroundColor: ink,
    child: Text(
      initials.isEmpty ? 'D' : initials,
      style: TextStyle(fontSize: size * .33, fontWeight: FontWeight.bold),
    ),
  );
  if (photo != null && photo.startsWith('data:image/jpeg;base64,')) {
    try {
      return ClipOval(
        child: Image.memory(
          base64Decode(photo.split(',').last),
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback,
        ),
      );
    } on FormatException {
      return fallback;
    }
  }
  return fallback;
}

Widget panel(List<Widget> children, {Color color = card}) => Container(
  width: double.infinity,
  padding: const EdgeInsets.all(17),
  decoration: BoxDecoration(
    color: color,
    borderRadius: radius,
    border: Border.all(color: ink.withAlpha(26)),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: children,
  ),
);

Widget heading(String title) => Padding(
  padding: const EdgeInsets.only(top: 18, bottom: 10),
  child: Text(title, style: titleStyle),
);
Widget chips(Iterable<String> items) => Wrap(
  spacing: 6,
  runSpacing: 6,
  children: [
    for (final item in items)
      DecoratedBox(
        decoration: BoxDecoration(
          color: sky.withAlpha(140),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 9),
          child: Text(
            item,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      ),
  ],
);

void notice(BuildContext context, Object message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('$message')));
}

Future<T?> open<T>(BuildContext context, Widget screen) =>
    Navigator.push<T>(context, MaterialPageRoute(builder: (_) => screen));

/// Keeps requests out of build() and supports pull-to-refresh and retry.
class Loaded<T> extends StatefulWidget {
  final Future<T> Function() load;
  final Widget Function(T, Future<void> Function()) body;
  const Loaded(this.load, this.body, {super.key});
  @override
  State<Loaded<T>> createState() => _LoadedState<T>();
}

class _LoadedState<T> extends State<Loaded<T>> {
  late Future<T> future = widget.load();
  Future<void> refresh() async {
    if (!mounted) return;
    final next = widget.load();
    setState(() {
      future = next;
    });
    try {
      await future;
    } catch (_) {
      /* FutureBuilder displays the error. */
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: future,
    builder: (context, s) {
      if (s.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (s.hasError) {
        return Center(
          child: Padding(
            padding: pad,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(s.error.toString()),
                gap,
                OutlinedButton(
                  onPressed: refresh,
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
        );
      }
      return RefreshIndicator(
        onRefresh: refresh,
        child: widget.body(s.data as T, refresh),
      );
    },
  );
}
