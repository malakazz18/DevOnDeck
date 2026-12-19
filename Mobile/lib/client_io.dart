import 'dart:io';

import 'package:http/io_client.dart';

final serverHost = Platform.isAndroid ? '10.0.2.2' : '127.0.0.1';

IOClient newClient() => IOClient(
  HttpClient()
    ..connectionTimeout = const Duration(seconds: 10),
);
