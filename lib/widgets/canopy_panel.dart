import 'package:flutter/material.dart';

import '../theme.dart';

/// Warm accent and solid contrast frame the main message on each screen.
class CanopyPanel extends StatelessWidget {
  const CanopyPanel({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.description,
    this.photoAsset,
    this.accent = sprout,
    this.color = canopy,
    this.footer,
  });

  final String eyebrow, title, description;
  final String? photoAsset;
  final Color accent, color;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: LayoutBuilder(builder: (context, box) {
        final wide = box.maxWidth >= 550;
        final inset = wide ? 29.0 : 19.0;
        return Stack(children: [
          Positioned.fill(child: ColoredBox(color: color)),
          if (photoAsset case final asset?)
            Positioned.fill(
              left: box.maxWidth * (wide ? .38 : .19),
              child: ExcludeSemantics(
                child: Image.asset(asset,
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    errorBuilder: (_, error, stack) => const SizedBox.shrink()),
              ),
            ),
          Positioned.fill(
            child: DecoratedBox(
                decoration: BoxDecoration(
                    gradient: LinearGradient(
              colors: [
                color,
                color.withValues(alpha: .96),
                color.withValues(alpha: wide ? .24 : .63)
              ],
              stops: [0, wide ? .48 : .50, 1],
            ))),
          ),
          if (photoAsset == null)
            Positioned(
                right: -39,
                bottom: -92,
                child: IgnorePointer(child: _CanopyRings(accent: accent))),
          Padding(
            padding: EdgeInsets.symmetric(
                horizontal: inset, vertical: wide ? 27 : 20),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                  maxWidth: wide ? box.maxWidth * .60 : box.maxWidth),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(eyebrow,
                        style: TextStyle(
                            color: accent,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.4)),
                    const SizedBox(height: 8),
                    Text(title,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: canopyText,
                          fontSize: wide ? 36 : 27,
                          height: 1.08,
                          fontWeight: FontWeight.w800,
                        )),
                    const SizedBox(height: 9),
                    Text(description,
                        style:
                            const TextStyle(color: canopyMuted, height: 1.39)),
                    if (footer != null) ...[
                      const SizedBox(height: 14),
                      footer!
                    ],
                  ]),
            ),
          ),
        ]);
      }),
    );
  }
}

class _CanopyRings extends StatelessWidget {
  const _CanopyRings({required this.accent});
  final Color accent;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 235,
        height: 235,
        child: Stack(alignment: Alignment.center, children: [
          for (final size in [220.0, 172.0, 124.0])
            Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: accent.withAlpha(48), width: 1.3),
                )),
          Icon(Icons.spa_outlined, color: accent.withAlpha(66), size: 73),
        ]),
      );
}
