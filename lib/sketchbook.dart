// sketchbook.dart — HAND-DRAWN SKETCHBOOK DESIGN SYSTEM (BERSAMA)
// ═══════════════════════════════════════════════════════════════════════════
// Design system hand-drawn yang di-share ke semua halaman tools, diambil
// 1:1 dari bahasa desain landing.dart (HAND-DRAWN CLEAN ANIME EDITION):
//   • Palet kertas (paper) + tinta (ink) hangat
//   • Font: PermanentMarker (judul), PatrickHand (body), ShareTechMono (mono)
//   • Border organik asimetris (radius beda tiap sudut) + bayangan tinta offset
//   • Tekstur titik kertas halus (dot grid) di latar & kartu
// ═══════════════════════════════════════════════════════════════════════════
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

// ═══════════════════════════════════════════════════════════════════════════
// PALET WARNA HAND-DRAWN (sama dengan _C di landing.dart)
// ═══════════════════════════════════════════════════════════════════════════
class Sk {
  static const paper = Color(0xFFFCF8F2); // --paper
  static const paperCard = Color(0xF0FFFDF9); // rgba(255, 253, 249, 0.94)
  static const paperSolid = Color(0xFFFFFDF9); // --paper-solid
  static const paperTint = Color(0xFFF3ECE0); // --paper-tint
  static const ink = Color(0xFF231F20); // --ink
  static const inkSoft = Color(0xFF5C554F); // --ink-soft
  static const yellow = Color(0xFFFFD43B); // --yellow
  static const yellowSoft = Color(0xFFFFF3BF); // --yellow-soft
  static const blue = Color(0xFF339AF0); // --blue
  static const blueDeep = Color(0xFF1C7ED6); // .title-word-blue
  static const blueSoft = Color(0xFFD0EBFF); // --blue-soft
  static const green = Color(0xFF51CF66); // --green
  static const coral = Color(0xFFFF6B6B); // --coral
  static const amber = Color(0xFFF59F00); // aksen hangat
}

// ═══════════════════════════════════════════════════════════════════════════
// GAYA TEKS (PermanentMarker = arsitek, PatrickHand = body, ShareTechMono)
// ═══════════════════════════════════════════════════════════════════════════
TextStyle skTitle(
  double size, {
  Color color = Sk.ink,
  double spacing = 0,
  double? height,
  List<Shadow>? shadows,
}) {
  return TextStyle(
    fontFamily: 'PermanentMarker',
    fontSize: size,
    color: color,
    letterSpacing: spacing,
    height: height,
    shadows: shadows,
  );
}

TextStyle skBody(
  double size, {
  Color color = Sk.ink,
  double? height,
  FontWeight? weight,
}) {
  return TextStyle(
    fontFamily: 'PatrickHand',
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: height,
  );
}

TextStyle skMono(
  double size, {
  Color color = Sk.ink,
  double spacing = 0,
  FontWeight? weight,
  double? height,
}) {
  return TextStyle(
    fontFamily: 'ShareTechMono',
    fontSize: size,
    color: color,
    letterSpacing: spacing,
    fontWeight: weight,
    height: height,
  );
}

// ═══════════════════════════════════════════════════════════════════════════
// BORDER ORGANIK ASIMETRIS (radius beda tiap sudut, garis tinta tegas)
// ═══════════════════════════════════════════════════════════════════════════
class SkBorder extends OutlinedBorder {
  final double borderWidth;
  final Radius topLeft;
  final Radius topRight;
  final Radius bottomRight;
  final Radius bottomLeft;

  const SkBorder({
    required this.borderWidth,
    required this.topLeft,
    required this.topRight,
    required this.bottomRight,
    required this.bottomLeft,
  });

  // Kartu utama — organik besar (dari _MainCardBorder landing.dart)
  factory SkBorder.card([double w = 3.0]) => SkBorder(
        borderWidth: w,
        topLeft: const Radius.elliptical(22, 26),
        topRight: const Radius.elliptical(28, 20),
        bottomRight: const Radius.elliptical(20, 28),
        bottomLeft: const Radius.elliptical(26, 22),
      );

  // Tombol CTA (dari _CtaShapeBorder landing.dart)
  factory SkBorder.cta([double w = 2.5]) => SkBorder(
        borderWidth: w,
        topLeft: const Radius.circular(15),
        topRight: const Radius.circular(19),
        bottomRight: const Radius.circular(14),
        bottomLeft: const Radius.circular(17),
      );

  // Pill kecil (dari _FeaturePillBorder landing.dart)
  factory SkBorder.pill([double w = 2.2]) => SkBorder(
        borderWidth: w,
        topLeft: const Radius.circular(13),
        topRight: const Radius.circular(16),
        bottomRight: const Radius.circular(12),
        bottomLeft: const Radius.circular(15),
      );

  // Modal dialog (dari _ModalCardBorder landing.dart)
  factory SkBorder.modal([double w = 3.0]) => SkBorder(
        borderWidth: w,
        topLeft: const Radius.circular(20),
        topRight: const Radius.circular(26),
        bottomRight: const Radius.circular(18),
        bottomLeft: const Radius.circular(24),
      );

  Path _path(Rect rect) => Path()
    ..addRRect(
      RRect.fromRectAndCorners(
        rect,
        topLeft: topLeft,
        topRight: topRight,
        bottomRight: bottomRight,
        bottomLeft: bottomLeft,
      ),
    );

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderWidth), textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas.drawPath(
      _path(rect),
      Paint()
        ..color = Sk.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth,
    );
  }

  @override
  OutlinedBorder copyWith({BorderSide? side, double? borderWidth}) =>
      SkBorder(
        borderWidth: borderWidth ?? this.borderWidth,
        topLeft: topLeft,
        topRight: topRight,
        bottomRight: bottomRight,
        bottomLeft: bottomLeft,
      );

  @override
  ShapeBorder scale(double t) => SkBorder(
        borderWidth: borderWidth * t,
        topLeft: topLeft * t,
        topRight: topRight * t,
        bottomRight: bottomRight * t,
        bottomLeft: bottomLeft * t,
      );

  @override
  BorderSide get side => BorderSide(color: Sk.ink, width: borderWidth);
}

// ═══════════════════════════════════════════════════════════════════════════
// PAINTER: TEKSTUR TITIK KERTAS SKETSA (dari _SubtleDotGridPainter landing)
// ═══════════════════════════════════════════════════════════════════════════
class SkDotGridPainter extends CustomPainter {
  final double step;
  final int alpha;
  const SkDotGridPainter({this.step = 20.0, this.alpha = 0x0F});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Color.fromARGB(alpha, 0x23, 0x1F, 0x20)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    final points = <Offset>[];
    for (double x = 8; x < size.width; x += step) {
      for (double y = 8; y < size.height; y += step) {
        points.add(Offset(x, y));
      }
    }
    canvas.drawPoints(ui.PointMode.points, points, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ═══════════════════════════════════════════════════════════════════════════
// SCAFFOLD HAND-DRAWN: latar kertas + titik sketsa + app bar kartu sketch
// ═══════════════════════════════════════════════════════════════════════════
class SketchScaffold extends StatelessWidget {
  final String title;
  final Widget body;
  final List<Widget>? actions;
  final Widget? fab;

  const SketchScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions,
    this.fab,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Sk.paper,
      body: SafeArea(
        child: Column(
          children: [
            // APP BAR KARTU SKETCH
            Container(
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              padding: const EdgeInsets.all(8),
              decoration: ShapeDecoration(
                color: Sk.paperSolid,
                shadows: const [
                  BoxShadow(color: Sk.ink, offset: Offset(4, 5)),
                ],
                shape: SkBorder.pill(2.8),
              ),
              child: Row(
                children: [
                  SketchBackButton(),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: skTitle(15, spacing: 0.8),
                    ),
                  ),
                  if (actions != null) ...actions!,
                ],
              ),
            ),

            // BODY DI ATAS KERTAS BERTITIK SKETSA
            Expanded(
              child: CustomPaint(
                painter: const SkDotGridPainter(step: 22, alpha: 0x0D),
                child: body,
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: fab,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// TOMBOL KEMBALI PILL SKETCH
// ═══════════════════════════════════════════════════════════════════════════
class SketchBackButton extends StatefulWidget {
  final VoidCallback? onTap;

  const SketchBackButton({super.key, this.onTap});

  @override
  State<SketchBackButton> createState() => _SketchBackButtonState();
}

class _SketchBackButtonState extends State<SketchBackButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        final cb = widget.onTap;
        if (cb != null) {
          cb();
        } else if (context.mounted) {
          Navigator.pop(context);
        }
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        transform: Matrix4.translationValues(
          _pressed ? 1.5 : 0.0,
          _pressed ? 1.5 : 0.0,
          0.0,
        ),
        width: 44,
        height: 44,
        decoration: ShapeDecoration(
          color: Sk.yellow,
          shadows: [
            BoxShadow(
              color: Sk.ink,
              offset: _pressed ? const Offset(1, 1) : const Offset(2.5, 3),
            ),
          ],
          shape: SkBorder.pill(2.2),
        ),
        child: const Icon(Icons.arrow_back_rounded, color: Sk.ink, size: 22),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// KARTU SKETCH: kertas solid + border organik + bayangan tinta + titik halus
// ═══════════════════════════════════════════════════════════════════════════
class SketchCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color color;
  final Color shadowColor;
  final double borderWidth;
  final bool dotGrid;

  const SketchCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.color = Sk.paperSolid,
    this.shadowColor = Sk.ink,
    this.borderWidth = 3.0,
    this.dotGrid = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: padding,
      decoration: ShapeDecoration(
        color: color,
        shadows: [BoxShadow(color: shadowColor, offset: const Offset(4, 5))],
        shape: SkBorder.card(borderWidth),
      ),
      child: dotGrid
          ? CustomPaint(
              painter: const SkDotGridPainter(step: 18.0, alpha: 0x12),
              child: child,
            )
          : child,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// TOMBOL CTA SKETCH (dari _SketchCtaButton landing.dart, ada efek tekan)
// ═══════════════════════════════════════════════════════════════════════════
class SketchButton extends StatefulWidget {
  final Color bg;
  final IconData? icon;
  final Color? iconColor;
  final Color? textColor;
  final String label;
  final double fontSize;
  final VoidCallback? onTap;

  const SketchButton({
    super.key,
    required this.bg,
    required this.label,
    required this.onTap,
    this.icon,
    this.iconColor,
    this.textColor,
    this.fontSize = 13.5,
  });

  @override
  State<SketchButton> createState() => _SketchButtonState();
}

class _SketchButtonState extends State<SketchButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final inkColor = widget.textColor ?? Sk.ink;
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap?.call();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        transform: Matrix4.translationValues(
          _pressed ? 2.0 : 0.0,
          _pressed ? 2.0 : 0.0,
          0.0,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: ShapeDecoration(
          color: widget.bg,
          shadows: [
            BoxShadow(
              color: Sk.ink,
              offset: _pressed ? const Offset(1, 1) : const Offset(3, 4),
            ),
          ],
          shape: SkBorder.cta(2.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.icon != null) ...[
              Icon(
                widget.icon,
                size: 19,
                color: widget.iconColor ?? inkColor,
              ),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: skTitle(widget.fontSize, color: inkColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// BADGE MONO KECIL (label pendek di dalam pill)
// ═══════════════════════════════════════════════════════════════════════════
class SketchBadge extends StatelessWidget {
  final String label;
  final Color bg;
  final Color color;

  const SketchBadge({
    super.key,
    required this.label,
    this.bg = Sk.ink,
    this.color = Sk.paperSolid,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: ShapeDecoration(
        color: bg,
        shape: SkBorder.pill(2.0),
      ),
      child: Text(
        label,
        style: skMono(9, color: color, weight: FontWeight.w700, spacing: 1.2),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// INPUT TEKS SKETCH (border tinta asimetris + ikon + kertas solid)
// ═══════════════════════════════════════════════════════════════════════════
class SketchField extends StatelessWidget {
  final TextEditingController? controller;
  final String hint;
  final IconData? icon;
  final bool enabled;
  final TextInputType? keyboard;
  final int? maxLines;
  final ValueChanged<String>? onSubmitted;

  const SketchField({
    super.key,
    this.controller,
    required this.hint,
    this.icon,
    this.enabled = true,
    this.keyboard,
    this.maxLines = 1,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(14),
        topRight: Radius.circular(17),
        bottomRight: Radius.circular(13),
        bottomLeft: Radius.circular(16),
      ),
      borderSide: const BorderSide(color: Sk.ink, width: 2.2),
    );
    return TextField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboard,
      maxLines: maxLines,
      onSubmitted: onSubmitted,
      style: skMono(13, weight: FontWeight.w700, height: 1.4),
      cursorColor: Sk.ink,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: skMono(12, color: Sk.inkSoft),
        prefixIcon: icon != null
            ? Icon(icon, color: Sk.inkSoft, size: 20)
            : null,
        filled: true,
        fillColor: enabled ? Sk.paperSolid : Sk.paperTint,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: border,
        enabledBorder: border,
        focusedBorder: border,
        disabledBorder: border,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// MODAL DIALOG SKETCH (dari _SketchModalDialog landing.dart)
// ═══════════════════════════════════════════════════════════════════════════
Future<T?> showSketchDialog<T>({
  required BuildContext context,
  required Widget child,
  bool barrierDismissible = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierColor: const Color(0xA6231F20),
    builder: (_) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 355),
        decoration: ShapeDecoration(
          color: Sk.paperSolid,
          shadows: const [
            BoxShadow(color: Sk.ink, offset: Offset(6, 7)),
          ],
          shape: SkBorder.modal(3.0),
        ),
        child: CustomPaint(
          painter: const SkDotGridPainter(step: 16.0, alpha: 0x14),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: child,
          ),
        ),
      ),
    ),
  );
}

// ═══════════════════════════════════════════════════════════════════════════
// TOAST ATAS LAYAR (dari _HudTopToast landing.dart)
// ═══════════════════════════════════════════════════════════════════════════
void showSkToast(BuildContext context, String message, {bool isError = false}) {
  final overlay = OverlayEntry(
    builder: (_) => IgnorePointer(
      child: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: isError ? Sk.coral : Sk.yellowSoft,
                border: Border.all(color: Sk.ink, width: 2.5),
                borderRadius: BorderRadius.circular(14),
                boxShadow: const [
                  BoxShadow(color: Sk.ink, offset: Offset(3, 4)),
                ],
              ),
              child: Text(
                message,
                style: skMono(
                  11,
                  color: isError ? Sk.paperSolid : Sk.ink,
                  weight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  Overlay.of(context, rootOverlay: true).insert(overlay);
  Future.delayed(const Duration(milliseconds: 2200), overlay.remove);
}
