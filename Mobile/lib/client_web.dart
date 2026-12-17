import 'package:http/browser_client.dart';
import 'package:http/http.dart' as http;

http.Client newClient() => BrowserClient()..withCredentials = true;
String get serverHost => 'localhost';
