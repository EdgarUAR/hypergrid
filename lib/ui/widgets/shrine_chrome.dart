import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../domain/models/difficulty.dart';

/// Base visual compartida Crimson Shrine UI para los 6 submenús (MNT-18).
///
/// Incluye fondo ilustrado del santuario, velo oscuro de contraste, marco kōshi,
/// mahoujin rotatorio sutil, pétalos animados (Animación 1) y cabecera ornamental.
class ShrineSubmenuScaffold extends StatefulWidget {
  const ShrineSubmenuScaffold({
    super.key,
    required this.title,
    this.subtitle,
    this.accentColor = HypergridTheme.gold,
    this.showBackButton = true,
    required this.body,
  });

  final String title;
  final String? subtitle;
  final Color accentColor;
  final bool showBackButton;
  final Widget body;

  @override
  State<ShrineSubmenuScaffold> createState() => _ShrineSubmenuScaffoldState();
}

class _ShrineSubmenuScaffoldState extends State<ShrineSubmenuScaffold>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambientController;

  @override
  void initState() {
    super.initState();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 26),
    )..repeat();
  }

  @override
  void dispose() {
    _ambientController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canPop = widget.showBackButton && Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: HypergridTheme.bg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/menu_shrine_bg.jpg',
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF1F0916),
                    Color(0xFF10050E),
                    HypergridTheme.bg,
                  ],
                ),
              ),
            ),
          ),

          // Velo oscuro graduado (~78 %) para legibilidad total en todos los submenús
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.36, 0.72, 1.0],
                colors: [
                  Color(0xD208030C),
                  Color(0xBC120512),
                  Color(0xCE0A040C),
                  Color(0xE207030A),
                ],
              ),
            ),
          ),

          // Marco kōshi, mahoujin sutil y pétalos cayendo (Animación 1)
          IgnorePointer(
            child: CustomPaint(
              painter: _ShrineSubmenuAmbientPainter(
                animation: _ambientController,
                accent: widget.accentColor,
              ),
            ),
          ),

          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                  child: Row(
                    children: [
                      if (canPop)
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: HypergridTheme.surface.withValues(alpha: 0.90),
                            border: Border.all(
                              color: HypergridTheme.gold.withValues(alpha: 0.65),
                              width: 1.3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: widget.accentColor.withValues(alpha: 0.16),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            tooltip:
                                MaterialLocalizations.of(context).backButtonTooltip,
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: HypergridTheme.goldBright,
                              size: 20,
                            ),
                            onPressed: () => Navigator.of(context).maybePop(),
                          ),
                        )
                      else
                        const SizedBox(width: 38),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ShaderMask(
                              shaderCallback: (bounds) => const LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  HypergridTheme.goldBright,
                                  HypergridTheme.gold,
                                  Color(0xFFE58A54),
                                ],
                              ).createShader(bounds),
                              child: Text(
                                widget.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontFamily: 'serif',
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.8,
                                  shadows: [
                                    Shadow(
                                      color: Color(0xCC000000),
                                      blurRadius: 10,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (widget.subtitle != null &&
                                widget.subtitle!.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                widget.subtitle!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontFamily: 'serif',
                                  color: HypergridTheme.gold,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 38),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: ShrineOrnamentDivider(accent: widget.accentColor),
                ),
                Expanded(child: widget.body),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta estilo laca oscura con bordes dobles y esquinas kōshi doradas (MNT-18).
class ShrinePanel extends StatelessWidget {
  const ShrinePanel({
    super.key,
    required this.child,
    this.accent = HypergridTheme.gold,
    this.highlighted = false,
    this.dimmed = false,
    this.padding = const EdgeInsets.all(14),
    this.borderRadius = 14,
    this.onTap,
    this.backgroundWidget,
  });

  final Widget child;
  final Color accent;
  final bool highlighted;
  final bool dimmed;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final VoidCallback? onTap;
  final Widget? backgroundWidget;

  @override
  Widget build(BuildContext context) {
    final borderColor = dimmed
        ? HypergridTheme.gold.withValues(alpha: 0.16)
        : (highlighted ? accent : accent.withValues(alpha: 0.58));

    final panelContent = Stack(
      children: [
        if (backgroundWidget != null)
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(borderRadius),
              child: backgroundWidget!,
            ),
          ),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: ShrineCornerOrnamentPainter(
                color: dimmed
                    ? Colors.white24
                    : HypergridTheme.gold.withValues(alpha: 0.72),
                cornerRadius: borderRadius,
              ),
            ),
          ),
        ),
        Padding(padding: padding, child: child),
      ],
    );

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dimmed
              ? [
                  HypergridTheme.surface.withValues(alpha: 0.48),
                  const Color(0x780E0510),
                ]
              : [
                  const Color(0xEA200D1D),
                  const Color(0xF0110612),
                ],
        ),
        border: Border.all(
          color: borderColor,
          width: highlighted ? 1.8 : 1.25,
        ),
        boxShadow: dimmed
            ? null
            : [
                BoxShadow(
                  color: accent.withValues(alpha: highlighted ? 0.24 : 0.10),
                  blurRadius: highlighted ? 16 : 10,
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(borderRadius),
        child: onTap != null
            ? InkWell(
                borderRadius: BorderRadius.circular(borderRadius),
                splashColor: accent.withValues(alpha: 0.22),
                onTap: onTap,
                child: panelContent,
              )
            : panelContent,
      ),
    );
  }
}

/// Divisor ornamental dorado con rombo central o etiqueta de sección (MNT-18).
class ShrineOrnamentDivider extends StatelessWidget {
  const ShrineOrnamentDivider({
    super.key,
    this.label,
    this.accent = HypergridTheme.gold,
  });

  final String? label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final lineLeft = Expanded(
      child: Container(
        height: 1.1,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.transparent,
              accent.withValues(alpha: 0.55),
              HypergridTheme.goldBright.withValues(alpha: 0.85),
            ],
          ),
        ),
      ),
    );

    final lineRight = Expanded(
      child: Container(
        height: 1.1,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              HypergridTheme.goldBright.withValues(alpha: 0.85),
              accent.withValues(alpha: 0.55),
              Colors.transparent,
            ],
          ),
        ),
      ),
    );

    final diamond = Transform.rotate(
      angle: math.pi / 4,
      child: Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(
          color: HypergridTheme.surface,
          border: Border.all(color: HypergridTheme.goldBright, width: 1.1),
        ),
      ),
    );

    if (label == null || label!.isEmpty) {
      return SizedBox(
        height: 10,
        child: Row(
          children: [
            lineLeft,
            const SizedBox(width: 8),
            diamond,
            const SizedBox(width: 8),
            lineRight,
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          lineLeft,
          const SizedBox(width: 8),
          diamond,
          const SizedBox(width: 8),
          Text(
            label!,
            style: TextStyle(
              fontFamily: 'serif',
              color: accent,
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(width: 8),
          diamond,
          const SizedBox(width: 8),
          lineRight,
        ],
      ),
    );
  }
}

/// Pestaña estilizada estilo sello sagrado para alternar vistas en submenús (MNT-18).
class ShrineSegmentedTab extends StatelessWidget {
  const ShrineSegmentedTab({
    super.key,
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    accent.withValues(alpha: 0.28),
                    HypergridTheme.surface.withValues(alpha: 0.94),
                  ],
                )
              : null,
          color: selected
              ? null
              : HypergridTheme.surface.withValues(alpha: 0.80),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? accent
                : HypergridTheme.gold.withValues(alpha: 0.24),
            width: selected ? 1.8 : 1.0,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.20),
                    blurRadius: 10,
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected) ...[
              Transform.rotate(
                angle: math.pi / 4,
                child: Container(
                  width: 6,
                  height: 6,
                  color: HypergridTheme.goldBright,
                ),
              ),
              const SizedBox(width: 7),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'serif',
                  color: selected
                      ? HypergridTheme.parchment
                      : HypergridTheme.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Barra compacta unificada de las 4 dificultades (MNT-18).
class ShrineDifficultyBar extends StatelessWidget {
  const ShrineDifficultyBar({
    super.key,
    required this.selected,
    required this.onSelected,
    this.showBulletCount = false,
  });

  final Difficulty selected;
  final ValueChanged<Difficulty> onSelected;
  final bool showBulletCount;

  static Color accentFor(Difficulty difficulty) => switch (difficulty) {
        Difficulty.easy => HypergridTheme.emerald,
        Difficulty.normal => HypergridTheme.gold,
        Difficulty.hard => HypergridTheme.crimsonGlow,
        Difficulty.lunatic => HypergridTheme.lunarViolet,
      };

  @override
  Widget build(BuildContext context) {
    return Row(
      children: Difficulty.values.map((d) {
        final isSelected = d == selected;
        final accent = accentFor(d);
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: d == Difficulty.values.last ? 0 : 6,
            ),
            child: GestureDetector(
              onTap: () => onSelected(d),
              child: Container(
                padding: EdgeInsets.symmetric(
                  vertical: showBulletCount ? 8 : 9,
                  horizontal: 2,
                ),
                decoration: BoxDecoration(
                  gradient: isSelected
                      ? LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            accent.withValues(alpha: 0.26),
                            HypergridTheme.surface.withValues(alpha: 0.94),
                          ],
                        )
                      : null,
                  color: isSelected
                      ? null
                      : HypergridTheme.surface.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected
                        ? accent
                        : HypergridTheme.gold.withValues(alpha: 0.22),
                    width: isSelected ? 1.8 : 1.0,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      d.label.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'serif',
                        color: isSelected
                            ? HypergridTheme.parchment
                            : HypergridTheme.textMuted,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (showBulletCount)
                      Text(
                        '${d.enemyBulletPoolCapacity} balas',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isSelected ? accent : HypergridTheme.textMuted,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// Medallón circular con halo radial y anillo mahoujin para retratos de sprites (MNT-18).
class ShrinePortraitMedallion extends StatelessWidget {
  const ShrinePortraitMedallion({
    super.key,
    required this.assetPath,
    required this.accent,
    this.size = 54,
    this.fallbackText,
    this.locked = false,
  });

  final String assetPath;
  final Color accent;
  final double size;
  final String? fallbackText;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _MahoujinMedallionPainter(
                accent: locked ? Colors.white24 : accent,
              ),
            ),
          ),
          Container(
            width: size - 6,
            height: size - 6,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: locked
                    ? const [Color(0x33FFFFFF), Color(0xCC110612)]
                    : [
                        accent.withValues(alpha: 0.30),
                        const Color(0xE8130714),
                      ],
              ),
              border: Border.all(
                color: locked
                    ? Colors.white24
                    : HypergridTheme.gold.withValues(alpha: 0.75),
                width: 1.2,
              ),
            ),
            child: locked
                ? const Icon(
                    Icons.lock_outline_rounded,
                    color: Colors.white38,
                    size: 20,
                  )
                : Image.asset(
                    assetPath,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => Center(
                      child: fallbackText != null
                          ? Text(
                              fallbackText!,
                              style: TextStyle(
                                fontFamily: 'serif',
                                color: accent,
                                fontSize: size * 0.30,
                                fontWeight: FontWeight.w900,
                              ),
                            )
                          : Icon(
                              Icons.auto_awesome_rounded,
                              color: accent,
                              size: size * 0.44,
                            ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Dibuja las esquinas ornamentales kōshi doradas dentro de tarjetas o modales (MNT-18).
class ShrineCornerOrnamentPainter extends CustomPainter {
  const ShrineCornerOrnamentPainter({
    required this.color,
    this.cornerRadius = 14,
  });

  final Color color;
  final double cornerRadius;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width < 28 || size.height < 28) return;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25;
    final accentPaint = Paint()
      ..color = color.withValues(alpha: 0.85)
      ..style = PaintingStyle.fill;

    const inset = 6.0;
    const arm = 10.0;
    final w = size.width;
    final h = size.height;

    final path = Path()
      // Superior izquierda
      ..moveTo(inset, inset + arm)
      ..lineTo(inset, inset)
      ..lineTo(inset + arm, inset)
      // Superior derecha
      ..moveTo(w - inset - arm, inset)
      ..lineTo(w - inset, inset)
      ..lineTo(w - inset, inset + arm)
      // Inferior izquierda
      ..moveTo(inset, h - inset - arm)
      ..lineTo(inset, h - inset)
      ..lineTo(inset + arm, h - inset)
      // Inferior derecha
      ..moveTo(w - inset - arm, h - inset)
      ..lineTo(w - inset, h - inset)
      ..lineTo(w - inset, h - inset - arm);
    canvas.drawPath(path, paint);

    // Puntos de remate en las esquinas
    for (final pt in [
      Offset(inset + arm + 2.5, inset),
      Offset(w - inset - arm - 2.5, inset),
      Offset(inset + arm + 2.5, h - inset),
      Offset(w - inset - arm - 2.5, h - inset),
    ]) {
      canvas.drawCircle(pt, 1.15, accentPaint);
    }
  }

  @override
  bool shouldRepaint(covariant ShrineCornerOrnamentPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.cornerRadius != cornerRadius;
}

class _MahoujinMedallionPainter extends CustomPainter {
  const _MahoujinMedallionPainter({required this.accent});

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final r = size.width * 0.48;
    final ringPaint = Paint()
      ..color = accent.withValues(alpha: 0.60)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    final innerPaint = Paint()
      ..color = HypergridTheme.gold.withValues(alpha: 0.40)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    canvas.drawCircle(center, r, ringPaint);
    for (int i = 0; i < 6; i++) {
      final a = i * math.pi / 3;
      final pt = Offset(
        center.dx + math.cos(a) * r,
        center.dy + math.sin(a) * r,
      );
      canvas.drawCircle(pt, 1.4, Paint()..color = accent);
    }
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(math.pi / 6);
    final side = r * 1.18;
    canvas.drawRect(
      Rect.fromCenter(center: Offset.zero, width: side, height: side),
      innerPaint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MahoujinMedallionPainter oldDelegate) =>
      oldDelegate.accent != accent;
}

class _ShrineSubmenuAmbientPainter extends CustomPainter {
  _ShrineSubmenuAmbientPainter({
    required this.animation,
    required this.accent,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;

    // 1) Marco dorado exterior kōshi muy sutil
    final framePaint = Paint()
      ..color = HypergridTheme.gold.withValues(alpha: 0.24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    const m = 8.0;
    canvas.drawRect(
      Rect.fromLTWH(m, m, size.width - m * 2, size.height - m * 2),
      framePaint,
    );

    // Esquinas geométricas sutiles del marco exterior
    const cPaintAlpha = 0.52;
    final cornerPaint = Paint()
      ..color = HypergridTheme.gold.withValues(alpha: cPaintAlpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    const arm = 18.0;
    final corners = Path()
      ..moveTo(m, m + arm)
      ..lineTo(m, m)
      ..lineTo(m + arm, m)
      ..moveTo(size.width - m - arm, m)
      ..lineTo(size.width - m, m)
      ..lineTo(size.width - m, m + arm)
      ..moveTo(m, size.height - m - arm)
      ..lineTo(m, size.height - m)
      ..lineTo(m + arm, size.height - m)
      ..moveTo(size.width - m - arm, size.height - m)
      ..lineTo(size.width - m, size.height - m)
      ..lineTo(size.width - m, size.height - m - arm);
    canvas.drawPath(corners, cornerPaint);

    // 2) Mahoujin rotatorio tenue detrás de la lista
    final center = Offset(size.width * 0.5, size.height * 0.44);
    final radius = math.min(size.width, size.height) * 0.36;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(t * math.pi * 2);

    final circlePaint = Paint()
      ..color = accent.withValues(alpha: 0.085)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    canvas.drawCircle(Offset.zero, radius, circlePaint);
    canvas.drawCircle(Offset.zero, radius * 0.80, circlePaint);

    for (final angle in [0.0, math.pi / 4]) {
      canvas.save();
      canvas.rotate(angle);
      final s = radius * 1.12;
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: s, height: s),
        circlePaint,
      );
      canvas.restore();
    }
    canvas.restore();

    // 3) 10 pétalos y chispas flotando con suavidad (Animación 1)
    final petalPaint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 10; i++) {
      final seed = i * 0.6180339;
      final progress = (t * (0.85 + (i % 3) * 0.20) + seed) % 1.0;
      final px =
          ((seed * 1.73 + math.sin(progress * math.pi * 2 + i) * 0.05) % 1.0) *
              size.width;
      final py = progress * (size.height + 24) - 12;

      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(progress * math.pi * 3 + i);
      petalPaint.color = (i.isEven
              ? const Color(0xFFFF9DB5)
              : HypergridTheme.goldBright)
          .withValues(alpha: 0.28);
      canvas.drawOval(
        const Rect.fromLTWH(-3.6, -1.7, 7.2, 3.4),
        petalPaint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ShrineSubmenuAmbientPainter oldDelegate) =>
      oldDelegate.accent != accent;
}
