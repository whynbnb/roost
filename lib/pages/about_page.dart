import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_info.dart';
import '../data/url_open.dart';
import '../l10n/app_localizations.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  Future<void> _openLink(BuildContext context, String url) async {
    final l = AppLocalizations.of(context)!;
    final ok = await openExternalUrl(url);
    if (ok || !context.mounted) return;
    await Clipboard.setData(ClipboardData(text: url));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l.aboutLinkCopied)),
    );
  }

  Future<void> _copyLink(BuildContext context, String url) async {
    final l = AppLocalizations.of(context)!;
    await Clipboard.setData(ClipboardData(text: url));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l.aboutLinkCopied)),
    );
  }

  Future<void> _showLicense(BuildContext context) async {
    final l = AppLocalizations.of(context)!;
    final text = await rootBundle.loadString('LICENSE');
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.aboutMitLicense),
        content: SizedBox(
          width: 560,
          height: 420,
          child: SingleChildScrollView(
            child: SelectableText(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontFamily: 'Menlo',
                    height: 1.55,
                  ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).closeButtonLabel),
          ),
        ],
      ),
    );
  }

  void _showDependencyLicenses(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    showLicensePage(
      context: context,
      applicationName: AppInfo.name,
      applicationVersion: AppInfo.versionLabel,
      applicationLegalese: '${l.aboutMitLicense} · ${AppInfo.copyright}',
      applicationIcon: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.asset(
          'assets/app_icon.png',
          width: 56,
          height: 56,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final displayName = l.appName == AppInfo.name
        ? AppInfo.name
        : '${l.appName} · ${AppInfo.name}';
    return Scaffold(
      appBar: AppBar(title: Text(l.aboutTitle)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
            children: [
              Center(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: scheme.shadow.withValues(alpha: 0.18),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: Image.asset(
                      'assets/app_icon.png',
                      width: 112,
                      height: 112,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                displayName,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                AppInfo.versionLabel,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 12),
              Text(
                l.aboutTagline,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.5,
                    ),
              ),
              const SizedBox(height: 24),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.info_outline),
                      title: Text(l.aboutVersion),
                      trailing: Text(
                        AppInfo.versionLabel,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.balance_outlined),
                      title: Text(l.aboutLicense),
                      subtitle: Text(l.aboutMitLicense),
                      trailing: TextButton(
                        onPressed: () => _showLicense(context),
                        child: Text(l.aboutViewLicense),
                      ),
                      onTap: () => _showLicense(context),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.code),
                      title: Text(l.aboutGitHub),
                      subtitle: Text(AppInfo.githubLabel),
                      trailing: IconButton(
                        tooltip: l.aboutCopyLink,
                        icon: const Icon(Icons.content_copy, size: 18),
                        onPressed: () => _copyLink(context, AppInfo.githubUrl),
                      ),
                      onTap: () => _openLink(context, AppInfo.githubUrl),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.copyright_outlined),
                      title: Text(l.aboutCopyright),
                      subtitle: Text(AppInfo.copyright),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _openLink(context, AppInfo.githubUrl),
                icon: const Icon(Icons.open_in_new, size: 18),
                label: Text(l.aboutOpenGitHub),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _showDependencyLicenses(context),
                icon: const Icon(Icons.description_outlined, size: 18),
                label: Text(l.aboutOpenSourceLicenses),
              ),
              const SizedBox(height: 20),
              Text(
                l.aboutBuiltWith,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
