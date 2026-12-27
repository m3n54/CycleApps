import 'package:flutter/material.dart';

class Avatar3DView extends StatelessWidget {
  const Avatar3DView({
    super.key,
    required this.assetPath,
    required this.fallbackEmoji,
    required this.accentColor,
    this.size = 64,
    this.isCircular = true,
    this.showRing = true,
    this.badgeEmoji,
    this.semanticsLabel,
  });

  final String assetPath;
  final String fallbackEmoji;
  final Color accentColor;
  final double size;
  final bool isCircular;
  final bool showRing;
  final String? badgeEmoji;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0;
    final cachePx = (size * dpr).round().clamp(64, 512);

    final image = Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      cacheWidth: cachePx,
      cacheHeight: cachePx,
      errorBuilder: (context, error, stackTrace) => Center(
        child: Text(
          fallbackEmoji,
          style: TextStyle(fontSize: size * 0.44),
        ),
      ),
    );

    final Widget content;
    if (isCircular) {
      content = Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: isDark
                ? [
                    accentColor.withValues(alpha: 0.32),
                    accentColor.withValues(alpha: 0.12),
                  ]
                : [
                    Colors.white,
                    accentColor.withValues(alpha: 0.2),
                  ],
            center: const Alignment(0, -0.15),
          ),
          border: showRing
              ? Border.all(
                  color: accentColor.withValues(alpha: isDark ? 0.65 : 0.45),
                  width: 2,
                )
              : null,
          boxShadow: [
            BoxShadow(
              color: accentColor.withValues(alpha: isDark ? 0.22 : 0.16),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipOval(
          child: Padding(
            padding: EdgeInsets.only(top: size * 0.04),
            child: image,
          ),
        ),
      );
    } else {
      final haloSize = size * 0.86;
      content = SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Positioned(
              bottom: 1,
              child: Container(
                width: size * 0.56,
                height: size * 0.11,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.1),
                  borderRadius: BorderRadius.circular(size),
                ),
              ),
            ),
            Container(
              width: haloSize,
              height: haloSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: isDark
                      ? [
                          accentColor.withValues(alpha: 0.34),
                          accentColor.withValues(alpha: 0.06),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.95),
                          accentColor.withValues(alpha: 0.22),
                        ],
                ),
                border: showRing
                    ? Border.all(
                        color: accentColor.withValues(alpha: isDark ? 0.35 : 0.22),
                        width: 1.5,
                      )
                    : null,
              ),
            ),
            image,
            if (badgeEmoji != null && badgeEmoji!.isNotEmpty)
              Positioned(
                right: 0,
                bottom: 2,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.3),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    badgeEmoji!,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    if (semanticsLabel == null) return content;
    return Semantics(
      label: semanticsLabel,
      image: true,
      child: content,
    );
  }
}
