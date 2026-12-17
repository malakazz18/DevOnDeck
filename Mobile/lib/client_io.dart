import 'dart:io';
import 'package:http/http.dart' as http;

http.Client newClient() => http.Client();
String get serverHost => Platform.isAndroid ? '10.0.2.2' : '127.0.0.1';
