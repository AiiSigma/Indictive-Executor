// glass_theme.dart — NEO-BRUTALISM SOURCE OF TRUTH (FULL)
// ═══════════════════════════════════════════════════════════════════════════
// File ini adalah "source of truth" palet & widget Neo-Brutalism.
// Gaya acuan: card putih, border hitam tebal 3-4px, shadow solid warna cerah,
// sudut tegas (radius 0-10), font Orbitron untuk judul & ShareTechMono untuk body.
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';

class GlassPalette {
  // Background & Surface
  static const Color bg = Color(0xFFF4F4F0); // cream
  static const Color surface = Color(0xFFFFFFFF); // putih bersih
  static const Color surfaceAlt = Color(0xFFE8E8E2);

  // Text & Border
  static const Color black = Color(0xFF000000);
  static const Color text = Color(0xFF000000);
  static const Color textSub = Color(0xFF444444);
  static const Color textDim = Color(0xFF888888);

  static const Color border = Color(0xFF000000);
  static const Color borderLit = Color(0xFF000000);

  // Warna nendang Neo-Brutalism
  static const Color yellow = Color(0xFFFFD600);
  static const Color green = Color(0xFF00E676);
  static const Color pink = Color(0xFFFF4081);
  static const Color purple = Color(0xFF7C4DFF);
  static const Color blue = Color(0xFF2979FF);
  static const Color orange = Color(0xFFFF9100);
  static const Color cyan = Color(0xFF00E5FF);
  static const Color red = Color(0xFFFF1744);

  static const Color white = Color(0xFFFFFFFF);
}

// ─── GLASS BG (Solid Color) ───
class GlassBg extends StatelessWidget {
  final Widget child;
  final String? bgAsset;
  final double blur;

  const GlassBg({
    super.key,
    required this.child,
    this.bgAsset,
    this.blur = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(color: GlassPalette.bg, child: child);
  }
}

// ─── GLASS CARD (Neo-Brutalism Style) ───
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double borderWidth;
  final Color? bgColor;
  final Color? borderColor;
  final Color? shadowColor;
  final Offset shadowOffset;
  final VoidCallback? onTap;
  final double? width;
  final double? height;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 8,
    this.borderWidth = 3,
    this.bgColor,
    this.borderColor,
    this.shadowColor,
    this.shadowOffset = const Offset(6, 6),
    this.onTap,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final bg = bgColor ?? GlassPalette.surface;
    final border = borderColor ?? GlassPalette.black;
    final shadow = shadowColor ?? GlassPalette.black;

    Widget card = Container(
      width: width,
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border, width: borderWidth),
        boxShadow: [
          BoxShadow(
            color: shadow,
            offset: shadowOffset,
            blurRadius: 0,
          ),
        ],
      ),
      child: child,
    );

    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: card);
    }
    return card;
  }
}

// ─── GLASS BADGE (Neo-Brutalism) ───
class GlassBadge extends StatelessWidget {
  final String text;
  final Color? bgColor;
  final Color? textColor;

  const GlassBadge({
    super.key,
    required this.text,
    this.bgColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor ?? GlassPalette.yellow,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: GlassPalette.black, width: 2),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: textColor ?? GlassPalette.black,
          fontSize: 10,
          fontWeight: FontWeight.w900,
          fontFamily: 'Orbitron',
        ),
      ),
    );
  }
}

// ─── GLASS BUTTON (Neo-Brutalism + isLoading) ───
class GlassButton extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color bgColor;
  final Color textColor;
  final double fontSize;
  final double radius;
  final bool hasArrow;
  final bool isLoading;
  final VoidCallback? onTap;

  const GlassButton({
    super.key,
    required this.text,
    this.icon,
    this.bgColor = GlassPalette.yellow,
    this.textColor = GlassPalette.black,
    this.fontSize = 14,
    this.radius = 6,
    this.hasArrow = false,
    this.isLoading = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: GlassPalette.black, width: 3),
          boxShadow: isLoading
              ? []
              : const [
                  BoxShadow(
                    color: GlassPalette.black,
                    offset: Offset(4, 4),
                    blurRadius: 0,
                  ),
                ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isLoading) ...[
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: GlassPalette.black,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'LOADING...',
                style: TextStyle(
                  color: textColor,
                  fontSize: fontSize,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'Orbitron',
                ),
              ),
            ] else ...[
              if (icon != null) ...[
                Icon(icon, color: textColor, size: 20),
                const SizedBox(width: 8),
              ],
              Text(
                text,
                style: TextStyle(
                  color: textColor,
                  fontSize: fontSize,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'Orbitron',
                ),
              ),
              if (hasArrow) ...[
                const SizedBox(width: 8),
                Icon(Icons.arrow_forward_rounded, color: textColor, size: 18),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

// ─── GLASS LIQUID NAV (Neo-Brutalism Bottom Nav) ───
class GlassLiquidNavItem {
  final IconData icon;
  final String label;
  final bool isCentral;
  const GlassLiquidNavItem({
    required this.icon,
    required this.label,
    this.isCentral = false,
  });
}

class GlassLiquidNav extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;
  final List<GlassLiquidNavItem> items;

  const GlassLiquidNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      decoration: BoxDecoration(
        color: GlassPalette.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: GlassPalette.black, width: 3),
        boxShadow: const [
          BoxShadow(
            color: GlassPalette.black,
            offset: Offset(4, 4),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(items.length, (index) {
          final item = items[index];
          final isActive = currentIndex == index;
          return GestureDetector(
            onTap: () => onTap(index),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isActive ? GlassPalette.yellow : GlassPalette.surface,
                borderRadius: BorderRadius.circular(6),
                border: isActive
                    ? Border.all(color: GlassPalette.black, width: 2)
                    : null,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    item.icon,
                    color: GlassPalette.black,
                    size: item.isCentral ? 28 : 22,
                  ),
                  if (!item.isCentral) ...[
                    const SizedBox(height: 4),
                    Text(
                      item.label,
                      style: const TextStyle(
                        color: GlassPalette.black,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Orbitron',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}