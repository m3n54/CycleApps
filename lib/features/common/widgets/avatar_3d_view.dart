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
    final cachePx = (size * dpr * 1.15).round().clamp(64, 512);

    final image = Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      alignment: Alignment.bottomCenter,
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

    final ringColor = showRing
        ? accentColor.withValues(alpha: isDark ? 0.65 : 0.45)
        : (isDark
            ? Colors.white.withValues(alpha: 0.14)
            : Colors.black.withValues(alpha: 0.08));

    final portrait = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: isDark
              ? [
                  accentColor.withValues(alpha: isCircular ? 0.34 : 0.42),
                  accentColor.withValues(alpha: isCircular ? 0.12 : 0.16),
                ]
              : [
                  Colors.white,
                  accentColor.withValues(alpha: isCircular ? 0.2 : 0.24),
                ],
          center: const Alignment(0, -0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(
              alpha: isDark ? (isCircular ? 0.22 : 0.3) : (isCircular ? 0.16 : 0.2),
            ),
            blurRadius: isCircular ? 10 : 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: ringColor,
          width: showRing ? (isCircular ? 2.0 : 2.2) : 1.0,
        ),
      ),
      child: ClipOval(
        child: Transform.translate(
          offset: Offset(0, size * 0.06),
          child: Transform.scale(
            scale: 1.12,
            alignment: Alignment.bottomCenter,
            child: image,
          ),
        ),
      ),
    );

    final hasBadge = badgeEmoji != null && badgeEmoji!.isNotEmpty;
    final Widget content = hasBadge
        ? SizedBox(
            width: size,
            height: size,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                portrait,
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E1325) : Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: accentColor.withValues(alpha: isDark ? 0.5 : 0.32),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: isDark ? 0.32 : 0.14),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      badgeEmoji!,
                      style: const TextStyle(fontSize: 13, height: 1.0),
                    ),
                  ),
                ),
              ],
            ),
          )
        : portrait;

    if (semanticsLabel == null) return content;
    return Semantics(
      label: semanticsLabel,
      image: true,
      child: content,
    );
  }
}
