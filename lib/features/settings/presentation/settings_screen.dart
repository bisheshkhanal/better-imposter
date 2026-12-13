import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:go_router/go_router.dart';

import 'package:better_imposter/core/config/app_links.dart';
import 'package:better_imposter/core/router/app_routes.dart';
import 'package:better_imposter/core/theme/app_theme.dart';
import 'package:better_imposter/core/widgets/mono_counter.dart';
import 'package:better_imposter/core/widgets/responsive_frame.dart';
import 'package:better_imposter/core/widgets/section_label.dart';

typedef UrlLauncherFn = Future<bool> Function(Uri url);

/// Case File settings and project links.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.urlLauncher});

  final UrlLauncherFn? urlLauncher;

  UrlLauncherFn get _effectiveLauncher => urlLauncher ?? _defaultUrlLauncher;

  static Future<bool> _defaultUrlLauncher(Uri url) =>
      launchUrl(url, mode: LaunchMode.platformDefault);

  Future<void> _launchUri(BuildContext context, Uri uri) async {
    try {
      final launched = await _effectiveLauncher(uri);
      if (!launched && context.mounted) _showFallbackSnackBar(context, uri);
    } catch (_) {
      if (context.mounted) _showFallbackSnackBar(context, uri);
    }
  }

  void _showFallbackSnackBar(BuildContext context, Uri uri) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        key: const Key('settings.fallbackSnackBar'),
        content: const Text('Could not open link.'),
        action: SnackBarAction(
          label: 'Copy',
          onPressed: () =>
              Clipboard.setData(ClipboardData(text: uri.toString())),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SETTINGS', key: Key('settings.title')),
      ),
      body: ResponsiveFrame(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.screen,
            AppSpace.x4,
            AppSpace.screen,
            AppSpace.x8,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const SectionLabel('Case file'),
              const SizedBox(height: AppSpace.x3),
              _SettingsGroup(
                children: <Widget>[
                  _SettingsRow(
                    key: const Key('settings.howToPlay'),
                    icon: Icons.help_outline,
                    title: 'How to play',
                    onTap: () => context.push(AppRoutes.howToPlay),
                  ),
                  const _SettingsRow(
                    key: Key('settings.language'),
                    icon: Icons.language,
                    title: 'Language',
                    trailing: 'English',
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.x8),
              const SectionLabel('Records'),
              const SizedBox(height: AppSpace.x3),
              _SettingsGroup(
                children: <Widget>[
                  _SettingsRow(
                    key: const Key('settings.privacy'),
                    icon: Icons.privacy_tip_outlined,
                    title: 'Privacy policy',
                    external: true,
                    onTap: () =>
                        _launchUri(context, Uri.parse(AppLinks.privacyUrl)),
                  ),
                  _SettingsRow(
                    key: const Key('settings.terms'),
                    icon: Icons.description_outlined,
                    title: 'Terms of use',
                    external: true,
                    onTap: () =>
                        _launchUri(context, Uri.parse(AppLinks.termsUrl)),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.x8),
              const SectionLabel('Project'),
              const SizedBox(height: AppSpace.x3),
              _SettingsGroup(
                children: <Widget>[
                  _SettingsRow(
                    key: const Key('settings.feedback'),
                    icon: Icons.feedback_outlined,
                    title: 'Send feedback',
                    external: true,
                    onTap: () =>
                        _launchUri(context, Uri.parse(AppLinks.feedbackUrl)),
                  ),
                  _SettingsRow(
                    key: const Key('settings.source'),
                    icon: Icons.code,
                    title: 'Source code',
                    external: true,
                    onTap: () =>
                        _launchUri(context, Uri.parse(AppLinks.sourceUrl)),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.x10),
              Center(
                child: FutureBuilder<PackageInfo>(
                  future: PackageInfo.fromPlatform(),
                  builder: (BuildContext context,
                      AsyncSnapshot<PackageInfo> snapshot) {
                    final version =
                        snapshot.hasData ? snapshot.data!.version : '...';
                    return Text(
                      'BETTER IMPOSTER · V$version',
                      key: const Key('settings.version'),
                      style: AppText.label11.copyWith(color: AppColors.fog),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.ink2,
        borderRadius: AppRadii.cardBorder,
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: <Widget>[
          for (int i = 0; i < children.length; i++) ...<Widget>[
            if (i > 0) const Divider(height: 1),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    super.key,
    required this.icon,
    required this.title,
    this.trailing,
    this.external = false,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? trailing;
  final bool external;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Icon(icon, color: AppColors.fog),
      title: Text(title,
          style: AppText.body16.copyWith(fontWeight: FontWeight.w500)),
      trailing: trailing != null
          ? MonoCounter(trailing!, color: AppColors.fog)
          : external
              ? const Icon(Icons.open_in_new, size: 18, color: AppColors.fog)
              : Icon(onTap == null ? null : Icons.chevron_right,
                  color: AppColors.fog),
    );
  }
}
