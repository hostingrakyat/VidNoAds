import 'package:flutter/material.dart';

import '../app_state.dart';
import '../compress/compressor.dart';
import '../l10n.dart';
import '../widgets/credits_bar.dart';
import 'compress_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _toggleLang() =>
      appLang.value = appLang.value == 'en' ? 'id' : 'en';

  void _about(BuildContext context, String lang) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(L10n.t(lang, 'about')),
        content: Text(L10n.t(lang, 'aboutBody')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(L10n.t(lang, 'close')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: appLang,
      builder: (context, lang, _) {
        final cs = Theme.of(context).colorScheme;
        return Scaffold(
          appBar: AppBar(
            titleSpacing: 12,
            title: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.compress, size: 22, color: cs.primary),
                ),
                const SizedBox(width: 10),
                Text(L10n.t(lang, 'appTitle')),
              ],
            ),
            centerTitle: false,
            actions: [
              IconButton(
                onPressed: _toggleLang,
                icon: const Icon(Icons.language),
                tooltip: 'Language',
              ),
              IconButton(
                onPressed: () => _about(context, lang),
                icon: const Icon(Icons.info_outline),
                tooltip: L10n.t(lang, 'about'),
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(
                      L10n.t(lang, 'chooseTask'),
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    _FeatureCard(
                      type: CompressType.video,
                      icon: Icons.movie_outlined,
                      tile: const Color(0xFF3949AB),
                      title: L10n.t(lang, 'video'),
                      subtitle: L10n.t(lang, 'videoSub'),
                      lang: lang,
                    ),
                    const SizedBox(height: 14),
                    _FeatureCard(
                      type: CompressType.image,
                      icon: Icons.image_outlined,
                      tile: const Color(0xFF2E7D32),
                      title: L10n.t(lang, 'image'),
                      subtitle: L10n.t(lang, 'imageSub'),
                      lang: lang,
                    ),
                    const SizedBox(height: 14),
                    _FeatureCard(
                      type: CompressType.pdf,
                      icon: Icons.picture_as_pdf_outlined,
                      tile: const Color(0xFFC62828),
                      title: L10n.t(lang, 'pdf'),
                      subtitle: L10n.t(lang, 'pdfSub'),
                      lang: lang,
                    ),
                  ],
                ),
              ),
              CreditsBar(lang: lang),
            ],
          ),
        );
      },
    );
  }
}

class _FeatureCard extends StatelessWidget {
  final CompressType type;
  final IconData icon;
  final Color tile;
  final String title;
  final String subtitle;
  final String lang;
  const _FeatureCard({
    required this.type,
    required this.icon,
    required this.tile,
    required this.title,
    required this.subtitle,
    required this.lang,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => CompressScreen(type: type)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: tile.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: tile, size: 30),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: cs.outline),
            ],
          ),
        ),
      ),
    );
  }
}
