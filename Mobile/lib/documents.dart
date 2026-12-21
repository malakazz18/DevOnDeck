import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'api.dart';

const _channel = MethodChannel('devondeck/documents');

/// Render just the requested page so a long CV never fills the image cache.
Future<({Uint8List image, int count})> renderCvPage(
  Uint8List pdf,
  int index,
) async {
  try {
    final page = await _channel.invokeMapMethod<String, dynamic>(
      'renderCvPage',
      {'bytes': pdf, 'index': index},
    );
    final image = page?['image'];
    final count = page?['count'];
    if (image is! Uint8List ||
        image.isEmpty ||
        count is! int ||
        count <= index) {
      throw const ApiError('This PDF page could not be read.');
    }
    return (image: image, count: count);
  } on MissingPluginException {
    throw const ApiError('PDF preview is unavailable on this platform.');
  } on PlatformException {
    throw const ApiError(
      'Cannot preview this PDF. Check that it is readable and unlocked.',
    );
  }
}

Future<Map<String, dynamic>?> pickDocument(String type) async {
  try {
    return await _channel.invokeMapMethod<String, dynamic>(type);
  } on PlatformException catch (e) {
    throw ApiError(e.message ?? 'Unable to open this file.');
  }
}

Future<String?> choosePhoto() async {
  final file = await pickDocument('photo');
  if (file == null) return null;
  return compute(compressPhoto, file['bytes'] as Uint8List);
}

String compressPhoto(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);

  if (decoded == null) {
    throw const ApiError('Please choose a JPEG or PNG image.');
  }

  final square = img.copyResizeCropSquare(
    img.bakeOrientation(decoded),
    size: 320,
  );

  for (final quality in [85, 70, 50, 30]) {
    final photo =
        'data:image/jpeg;base64,${base64Encode(img.encodeJpg(square, quality: quality))}';

    if (photo.length <= 100000) return photo;
  }

  throw const ApiError('Please choose a smaller image.');
}

/// Suggest missing values only. The editor requires an explicit save.
Json suggestions(String text, Json profile) {
  const sections = {
    'biography': [
      'summary',
      'profile',
      'about me',
      'professional summary',
      'profil',
      'objectif',
      'résumé',
      'à propos',
    ],
    'education': [
      'education',
      'formation',
      'formations',
      'éducation',
      'academic background',
    ],
    'experience': [
      'experience',
      'work experience',
      'professional experience',
      'expérience professionnelle',
      'expériences professionnelles',
      'expérience',
      'stages',
    ],
    'skills': [
      'skills',
      'technical skills',
      'compétences',
      'compétences techniques',
      'technologies',
    ],
    'skip': [
      'projects',
      'projets',
      'certifications',
      'languages',
      'langues',
      'contact',
      'portfolio',
      'interests',
      'references',
    ],
  };

  final result = <String, dynamic>{};
  final blocks = <String, List<String>>{};

  String? section;

  for (final raw in text.split('\n')) {
    var line = raw.trim();
    final label = line.split(':').first.trim().toLowerCase();

    for (final key in sections.keys) {
      if (sections[key]!.contains(label)) {
        section = key;
        line = line.split(':').skip(1).join(':').trim();
        break;
      }
    }

    if (section != null && section != 'skip' && line.isNotEmpty) {
      (blocks[section] ??= []).add(line);
    }
  }

  for (final entry in blocks.entries) {
    if ((profile[entry.key] ?? '').toString().trim().isNotEmpty) {
      continue;
    }

    final value = entry.value.join(entry.key == 'skills' ? ', ' : ' ');

    result[entry.key] = value.substring(
      0,
      value.length.clamp(0, entry.key == 'biography' ? 2000 : 255),
    );
  }

  if (profile['workExperience'] == null) {
    final position = RegExp(
      r'^(.{2,150}?)\s+(?:at|chez)\s+(.{2,150})$',
      caseSensitive: false,
      multiLine: true,
    ).firstMatch((blocks['experience'] ?? []).join('\n'));

    if (position != null) {
      result['workExperience'] = {
        'role': position[1],
        'company': position[2],
        'duties': '',
      };
    }
  }

  if ((profile['portfolio'] ?? '').toString().trim().isEmpty) {
    final url =
        RegExp(
          r'(?:https?://)?(?:www\.)?(?:github|gitlab)\.com/[\w-]+',
          caseSensitive: false,
        ).firstMatch(text)?[0] ??
        RegExp(
          r'(?:portfolio|website|site web)\s*:\s*(https?://[^\s<>]+)',
          caseSensitive: false,
        ).firstMatch(text)?[1];

    if (url != null && url.length <= 247) {
      result['portfolio'] = url.startsWith('http') ? url : 'https://$url';
    }
  }

  List<String> items(String key) => List<String>.from(profile[key] ?? []);

  final main = items('featuredLanguages'), other = items('otherLanguages');

  List<String> find(String options, List<String> existing) => options
      .split('|')
      .where(
        (s) =>
            !existing.any((e) => e.toLowerCase() == s.toLowerCase()) &&
            RegExp(
              r'(^|[^\w])' + RegExp.escape(s) + r'(?![\w+#])',
              caseSensitive: false,
            ).hasMatch(text),
      )
      .toList();

  final added = find(
    'JavaScript|TypeScript|Python|Java|C++|C#|PHP|Kotlin|Swift|Dart|Ruby|Rust|SQL|Scala|Bash|Go|C',
    [...main, ...other],
  );

  if (added.isNotEmpty) {
    final room = (5 - main.length).clamp(0, 5);

    result['featuredLanguages'] = [...main, ...added.take(room)];

    result['otherLanguages'] = [...other, ...added.skip(room)];
  }

  for (final e in {
    'frameworks':
        'Spring Boot|Angular|Django|Flask|FastAPI|Next.js|Vue.js|Laravel|Flutter|Express|.NET',
    'libraries': 'React|NumPy|pandas|scikit-learn|PyTorch|TensorFlow|Redux',
  }.entries) {
    final current = items(e.key), extra = find(e.value, current);

    if (extra.isNotEmpty) {
      result[e.key] = [...current, ...extra];
    }
  }

  return result;
}

// ============================================
// DEV-13 : ENREGISTREMENT DU CV SUR ANDROID
// ============================================

Future<bool> savePdfDocument(Uint8List bytes, String filename) async {
  // Vérifier que le fichier n'est pas vide
  if (bytes.isEmpty) {
    throw const ApiError('The PDF file is empty.');
  }

  // Nettoyer le nom du fichier
  final safeName = filename.replaceAll(RegExp(r'[^a-zA-Z0-9 ._-]'), '_').trim();

  // Ajouter l'extension PDF si nécessaire
  final name = safeName.isEmpty
      ? 'candidate-cv.pdf'
      : safeName.toLowerCase().endsWith('.pdf')
      ? safeName
      : '$safeName.pdf';

  try {
    // Appeler la méthode Kotlin de MainActivity.kt
    final saved = await _channel.invokeMethod<bool>('savePdf', {
      'bytes': bytes,
      'filename': name,
    });

    // true : fichier enregistré
    // false : enregistrement annulé
    return saved ?? false;
  } on PlatformException catch (e) {
    throw ApiError(e.message ?? 'Unable to save the PDF file.');
  } on MissingPluginException {
    throw const ApiError('PDF saving is not available on this platform.');
  }
}
