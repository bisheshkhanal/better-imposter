import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Signature for a function that launches a [Uri].
///
/// Returns `true` if the URL was launched successfully.
typedef UrlLauncherFn = Future<bool> Function(Uri url);

/// Settings screen — language, legal links, support, donation, version.
///
/// Standard secondary screen with an AppBar back button.
/// Uses injectable [UrlLauncherFn] for testability.
class SettingsScreen extends StatelessWidget {
  /// Creates a settings screen.
  ///
  /// [urlLauncher] overrides the default URL launcher (useful for testing).
  /// Pass `null` (default) to use [launchUrl] from `url_launcher`.
  const SettingsScreen({
    super.key,
    this.urlLauncher,
  });

  /// Optional URL launcher override for testing.
  /// When `null`, the screen uses [launchUrl] from `url_launcher`.
  final UrlLauncherFn? urlLauncher;

  UrlLauncherFn get _effectiveLauncher => urlLauncher ?? _defaultUrlLauncher;

  /// Support email address.
  static const String supportEmail = 'support@betterimposter.app';

  /// Terms of Use URL.
  static const String termsUrl = 'https://betterimposter.app/terms';

  /// Privacy Policy URL.
  static const String privacyUrl = 'https://betterimposter.app/privacy';

  /// Donation / tip jar URL.
  static const String donateUrl = 'https://ko-fi.com/betterimposter';

  static Future<bool> _defaultUrlLauncher(Uri url) => launchUrl(url,
      mode: LaunchMode
          .platformDefault); // platformDefault works on both web and mobile

  Future<void> _launchUri(BuildContext context, Uri uri) async {
    try {
      final launched = await _effectiveLauncher(uri);
      if (!launched && context.mounted) {
        _showFallbackSnackBar(context, uri);
      }
    } catch (_) {
      if (context.mounted) {
        _showFallbackSnackBar(context, uri);
      }
    }
  }

  void _showFallbackSnackBar(BuildContext context, Uri uri) {
    final isEmail = uri.scheme == 'mailto';
    final displayText = isEmail ? supportEmail : uri.toString();
    final message = isEmail
        ? 'Could not open email client. Reach us at $supportEmail'
        : 'Could not open link.';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        key: const Key('settings.fallbackSnackBar'),
        content: Text(message),
        action: SnackBarAction(
          label: 'Copy',
          onPressed: () {
            Clipboard.setData(ClipboardData(text: displayText));
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Settings',
          key: const Key('settings.title'),
          style: theme.textTheme.titleLarge,
        ),
      ),
      body: ListView(
        children: [
          // ── Language ────────────────────────────────────────────
          ListTile(
            key: const Key('settings.language'),
            leading: const Icon(Icons.language),
            title: const Text('Language'),
            subtitle: const Text('English'),
          ),
          const Divider(),

          // ── Legal ──────────────────────────────────────────────
          ListTile(
            key: const Key('settings.terms'),
            leading: const Icon(Icons.description_outlined),
            title: const Text('Terms of Use'),
            trailing: const Icon(Icons.open_in_new, size: 18),
            onTap: () => _launchUri(context, Uri.parse(termsUrl)),
          ),
          ListTile(
            key: const Key('settings.privacy'),
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy Policy'),
            trailing: const Icon(Icons.open_in_new, size: 18),
            onTap: () => _launchUri(context, Uri.parse(privacyUrl)),
          ),
          const Divider(),

          // ── Contact & Support ──────────────────────────────────
          ListTile(
            key: const Key('settings.support'),
            leading: const Icon(Icons.mail_outline),
            title: const Text('Contact Support'),
            subtitle: const Text(supportEmail),
            trailing: const Icon(Icons.open_in_new, size: 18),
            onTap: () => _launchUri(
              context,
              Uri(
                scheme: 'mailto',
                path: supportEmail,
                queryParameters: <String, String>{
                  'subject': 'BetterImposter Support',
                },
              ),
            ),
          ),
          ListTile(
            key: const Key('settings.donate'),
            leading: const Icon(Icons.favorite_outline),
            title: const Text('Support the App'),
            trailing: const Icon(Icons.open_in_new, size: 18),
            onTap: () => _launchUri(context, Uri.parse(donateUrl)),
          ),
          const Divider(),

          // ── Version ────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            child: FutureBuilder<PackageInfo>(
              future: PackageInfo.fromPlatform(),
              builder: (context, snapshot) {
                final version =
                    snapshot.hasData ? snapshot.data!.version : '...';
                return Text(
                  'Version $version',
                  key: const Key('settings.version'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
