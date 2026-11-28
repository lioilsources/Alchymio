/// App-wide constants.
abstract final class AppConfig {
  /// Where "Did you find a mistake?" sends its prefilled e-mail (DECISIONS
  /// §2.4). The app itself sends nothing; it only opens the mail client.
  static const feedbackEmail = 'business@olin.now';

  /// Shown in the feedback e-mail; CI may pass the real one.
  static const appVersion = String.fromEnvironment('APP_VERSION', defaultValue: '0.1.0');
}
