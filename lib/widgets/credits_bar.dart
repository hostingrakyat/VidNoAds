import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n.dart';

class CreditsBar extends StatelessWidget {
  final String lang;
  final bool onDark;
  const CreditsBar({super.key, required this.lang, this.onDark = false});

  static const _tiktok = 'https://www.tiktok.com/@ir.riovansroring';
  static const _instagram = 'https://www.instagram.com/ir.riovansroring/';
  static const _youtube = 'https://youtube.com/@ir.riovanroring';

  Future<void> _open(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      // Link unavailable on this device; fail silently.
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fg = onDark ? Colors.white : cs.onSurfaceVariant;
    final body = SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              L10n.t(lang, 'createdBy'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _Social(
                  icon: Icons.music_note,
                  label: 'TikTok',
                  color: fg,
                  onTap: () => _open(_tiktok),
                ),
                _Social(
                  icon: Icons.camera_alt_outlined,
                  label: 'Instagram',
                  color: fg,
                  onTap: () => _open(_instagram),
                ),
                _Social(
                  icon: Icons.play_circle_outline,
                  label: 'YouTube',
                  color: fg,
                  onTap: () => _open(_youtube),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (onDark) return body;
    return Material(color: cs.surfaceContainerHighest, child: body);
  }
}

class _Social extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _Social({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 12, color: color)),
          ],
        ),
      ),
    );
  }
}
