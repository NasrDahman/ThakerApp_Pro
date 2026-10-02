class AppConfig {
  static const aiBaseUrl = String.fromEnvironment('THAKER_AI_BASE_URL');
  static const aiFallbackUrl = String.fromEnvironment('THAKER_AI_FALLBACK_URL');
  static const aiTimeoutSeconds = int.fromEnvironment(
    'THAKER_AI_TIMEOUT_SECONDS',
    defaultValue: 35,
  );

  static List<String> get aiEndpoints => [
        if (aiBaseUrl.trim().isNotEmpty) aiBaseUrl.trim(),
        if (aiFallbackUrl.trim().isNotEmpty &&
            aiFallbackUrl.trim() != aiBaseUrl.trim())
          aiFallbackUrl.trim(),
      ];

  static bool get aiConfigured => aiEndpoints.isNotEmpty;
}
