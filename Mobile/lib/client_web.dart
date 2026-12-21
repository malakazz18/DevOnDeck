import 'package:http/browser_client.dart';

const serverHost = 'localhost';

BrowserClient newClient() => BrowserClient()..withCredentials = true;
