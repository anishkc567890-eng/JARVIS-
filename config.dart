class JarvisConfig {
  // Android emulator: http://10.0.2.2:8000
  // Windows desktop:  http://127.0.0.1:8000
  // Physical phone:   http://YOUR_PC_LAN_IP:8000
  static const String apiBaseUrl = 'http://127.0.0.1:8000';

  // Development-only shared token. Do not ship a shared secret in a public app.
  // Replace with user sign-in and secure token storage for production.
  static const String appToken = 'replace-with-a-long-random-token';
}
