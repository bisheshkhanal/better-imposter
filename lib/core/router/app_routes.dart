/// Named route paths for GoRouter navigation.
///
/// Use these constants instead of hardcoded strings to ensure
/// consistent routing across the app.
class AppRoutes {
  AppRoutes._();

  /// Home / setup screen.
  static const String setup = '/';

  /// Per-player word reveal phase.
  static const String reveal = '/reveal';

  /// Discussion / turn-taking phase.
  static const String discussion = '/discussion';

  /// Voting phase to identify the imposter.
  static const String voting = '/voting';

  /// Round results / end screen.
  static const String roundEnd = '/round-end';

  /// App settings (language, legal, support).
  static const String settings = '/settings';

  /// Game rules / instructions.
  static const String howToPlay = '/how-to-play';
}
