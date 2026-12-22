
class JarvisConfig {
  static const String apiBaseUrl =
      'https://jarvis-nkn0.onrender.com';

  static const String appToken = String.fromEnvironment(
    'JARVIS_APP_TOKEN',
    defaultValue: '',
  );
}
