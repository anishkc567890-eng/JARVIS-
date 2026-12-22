class JarvisConfig {
  // Set these at cloud build time with --dart-define.
  static const String apiBaseUrl = String.fromEnvironment(
    'JARVIS_API_BASE_URL',
    defaultValue: 'https://YOUR-SERVICE.onrender.com',
  );

  // Personal prototype only. A shared token embedded in an APK can be extracted.
  // For a public release, replace this with real user authentication.
  static const String appToken = String.fromEnvironment(
    'JARVIS_APP_TOKEN',
    defaultValue: 'configure-this-before-building',
  );
}
