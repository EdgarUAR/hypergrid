import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../domain/models/difficulty.dart';
import '../../services/audio_service.dart';
import '../../services/storage_service.dart';
import 'game_screen.dart';
import 'high_scores_screen.dart';
import 'settings_screen.dart';
import 'stage_select_screen.dart';

/// Menú principal Crimson Shrine Danmaku de Hypergrid (RF-01, RF-02, MNT-06).
class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({
    super.key,
    required this.storageService,
    required this.audioService,
  });

  final StorageService storageService;
  final AudioService audioService;

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen>
    with SingleTickerProviderStateMixin {
  Difficulty _selectedDifficulty = Difficulty.normal;
  int _focusedIndex = 0;
  late final AnimationController _ambientController;

  @override
  void initState() {
    super.initState();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    )..repeat();
    widget.audioService.playBgm(BgmTrack.menu);
  }

  @override
  void dispose() {
    _ambientController.dispose();
    super.dispose();
  }

  Future<void> _openAndRefresh(int index, Widget screen) async {
    setState(() => _focusedIndex = index);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
    if (mounted) {
      setState(() {});
    }
  }

  void _exitApp() {
    setState(() => _focusedIndex = 4);
    SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final save = widget.storageService.data;
    final unlocked = save.unlockedStageMax;
    final defeatedCount =
        save.defeatedBosses[_selectedDifficulty]?.length ?? 0;

    return Scaffold(
      backgroundColor: HypergridTheme.bg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Fondo ilustrado limpio del santuario nocturno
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
                    Color(0xFF0A050C),
                  ],
                ),
              ),
            ),
          ),

          // Viñeta oscura sutil para garantizar contraste del título y botones
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.35, 0.72, 1.0],
                colors: [
                  Color(0x6608030A),
                  Color(0x44120510),
                  Color(0x990A040C),
                  Color(0xCC070309),
                ],
              ),
            ),
          ),

          // Marco dorado kōshi, mahoujin rotatorio, pétalos, ofudas y danmaku animados
          IgnorePointer(
            child: CustomPaint(
              painter: _ShrineMenuAmbientPainter(animation: _ambientController),
            ),
          ),

          // Interfaz interactiva segura y adaptable a cualquier pantalla
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 14,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Spacer(flex: 1),

                            // Título ornamental estilo Touhou
                            Center(
                              child: ShaderMask(
                                shaderCallback: (bounds) =>
                                    const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    HypergridTheme.goldBright,
                                    HypergridTheme.gold,
                                    Color(0xFFD94A38),
                                  ],
                                ).createShader(bounds),
                                child: const Text(
                                  'HYPERGRID',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'serif',
                                    color: Colors.white,
                                    fontSize: 40,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 4.5,
                                    shadows: [
                                      Shadow(
                                        color: Color(0xCC5A0B18),
                                        blurRadius: 16,
                                        offset: Offset(0, 3),
                                      ),
                                      Shadow(
                                        color: Color(0x99FFB84D),
                                        blurRadius: 10,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),

                            // Subtítulo bilingüe ornamental
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 28,
                                  height: 1.2,
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.transparent,
                                        HypergridTheme.gold,
                                      ],
                                    ),
                                  ),
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 10),
                                  child: Text(
                                    '弾幕格子 ~ Hypergrid',
                                    style: TextStyle(
                                      fontFamily: 'serif',
                                      color: HypergridTheme.goldBright,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.0,
                                      shadows: [
                                        Shadow(
                                          color: Colors.black87,
                                          blurRadius: 6,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Container(
                                  width: 28,
                                  height: 1.2,
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        HypergridTheme.gold,
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '6 Santuarios · 6 Jefes · 36 Fases',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'serif',
                                color: HypergridTheme.textMuted
                                    .withValues(alpha: 0.92),
                                fontSize: 11.5,
                                letterSpacing: 0.8,
                                shadows: const [
                                  Shadow(color: Colors.black, blurRadius: 6),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),

                            // Selector compacto de dificultad (RF-02, D-02)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: HypergridTheme.surface
                                    .withValues(alpha: 0.80),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: HypergridTheme.gold
                                      .withValues(alpha: 0.45),
                                  width: 1.1,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x66000000),
                                    blurRadius: 12,
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'DIFICULTAD',
                                        style: TextStyle(
                                          fontFamily: 'serif',
                                          color: HypergridTheme.textMuted,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1.3,
                                        ),
                                      ),
                                      Text(
                                        'Capacidad: ${_selectedDifficulty.enemyBulletPoolCapacity} balas',
                                        style: const TextStyle(
                                          color: HypergridTheme.goldBright,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: Difficulty.values.map((d) {
                                      final selected = d == _selectedDifficulty;
                                      final accent = switch (d) {
                                        Difficulty.easy =>
                                          HypergridTheme.emerald,
                                        Difficulty.normal =>
                                          HypergridTheme.gold,
                                        Difficulty.hard =>
                                          HypergridTheme.crimsonGlow,
                                      };
                                      return Expanded(
                                        child: Padding(
                                          padding: EdgeInsets.only(
                                            right:
                                                d == Difficulty.hard ? 0 : 8,
                                          ),
                                          child: GestureDetector(
                                            onTap: () => setState(
                                              () => _selectedDifficulty = d,
                                            ),
                                            child: AnimatedContainer(
                                              duration: const Duration(
                                                milliseconds: 140,
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                vertical: 8,
                                              ),
                                              decoration: BoxDecoration(
                                                color: selected
                                                    ? accent.withValues(
                                                        alpha: 0.24,
                                                      )
                                                    : const Color(0xAA0C060E),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                border: Border.all(
                                                  color: selected
                                                      ? accent
                                                      : HypergridTheme.gold
                                                          .withValues(
                                                          alpha: 0.20,
                                                        ),
                                                  width: selected ? 1.6 : 1.0,
                                                ),
                                              ),
                                              child: Text(
                                                d.label.toUpperCase(),
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  fontFamily: 'serif',
                                                  color: selected
                                                      ? HypergridTheme.parchment
                                                      : HypergridTheme
                                                          .textMuted,
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w900,
                                                  letterSpacing: 0.9,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${_selectedDifficulty.description} · Jefes derrotados: $defeatedCount/6',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: HypergridTheme.textMuted,
                                      fontSize: 10.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 18),

                            // Lista principal estilo Touhou en español con cursor Yin-Yang llameante
                            _ShrineMenuEntry(
                              label: 'INICIAR',
                              trailingTag: 'Acto $unlocked/6',
                              active: _focusedIndex == 0,
                              animation: _ambientController,
                              onTap: () => _openAndRefresh(
                                0,
                                GameScreen(
                                  stageNumber: unlocked,
                                  difficulty: _selectedDifficulty,
                                  storageService: widget.storageService,
                                  audioService: widget.audioService,
                                ),
                              ),
                            ),
                            _ShrineMenuEntry(
                              label: 'ESCENARIOS',
                              active: _focusedIndex == 1,
                              animation: _ambientController,
                              onTap: () => _openAndRefresh(
                                1,
                                StageSelectScreen(
                                  initialDifficulty: _selectedDifficulty,
                                  storageService: widget.storageService,
                                  audioService: widget.audioService,
                                ),
                              ),
                            ),
                            _ShrineMenuEntry(
                              label: 'PUNTAJES',
                              active: _focusedIndex == 2,
                              animation: _ambientController,
                              onTap: () => _openAndRefresh(
                                2,
                                HighScoresScreen(
                                  storageService: widget.storageService,
                                ),
                              ),
                            ),
                            _ShrineMenuEntry(
                              label: 'AJUSTES',
                              active: _focusedIndex == 3,
                              animation: _ambientController,
                              onTap: () => _openAndRefresh(
                                3,
                                SettingsScreen(
                                  storageService: widget.storageService,
                                  audioService: widget.audioService,
                                ),
                              ),
                            ),
                            _ShrineMenuEntry(
                              label: 'SALIR',
                              active: _focusedIndex == 4,
                              animation: _ambientController,
                              onTap: _exitApp,
                            ),

                            const Spacer(flex: 2),
                            const SizedBox(height: 8),

                            const Text(
                              '1 dedo: mover · 2.º dedo: FOCUS · Doble toque 2.º dedo: BOMBA',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: HypergridTheme.textMuted,
                                fontSize: 10.5,
                                shadows: [
                                  Shadow(color: Colors.black, blurRadius: 6),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Ver 1.00a',
                                  style: TextStyle(
                                    color: HypergridTheme.textMuted,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '© 2026 HYPERGRID PROJECT',
                                  style: TextStyle(
                                    color: HypergridTheme.textMuted,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ShrineMenuEntry extends StatelessWidget {
  const _ShrineMenuEntry({
    required this.label,
    required this.active,
    required this.animation,
    required this.onTap,
    this.trailingTag,
  });

  final String label;
  final String? trailingTag;
  final bool active;
  final Animation<double> animation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          splashColor: HypergridTheme.crimsonGlow.withValues(alpha: 0.25),
          onTap: onTap,
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: active
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    gradient: LinearGradient(
                      colors: [
                        HypergridTheme.crimson.withValues(alpha: 0.28),
                        HypergridTheme.crimson.withValues(alpha: 0.04),
                        Colors.transparent,
                      ],
                    ),
                  )
                : null,
            child: Row(
              children: [
                SizedBox(
                  width: 34,
                  height: 34,
                  child: active
                      ? CustomPaint(
                          painter: _YinYangCursorPainter(animation: animation),
                        )
                      : Center(
                          child: Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: HypergridTheme.gold.withValues(alpha: 0.45),
                            ),
                          ),
                        ),
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'serif',
                    color: active
                        ? HypergridTheme.parchment
                        : HypergridTheme.goldBright.withValues(alpha: 0.82),
                    fontSize: active ? 22 : 19.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.2,
                    shadows: [
                      const Shadow(
                        color: Colors.black,
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                      if (active)
                        const Shadow(
                          color: Color(0xCCFF3B5C),
                          blurRadius: 14,
                        ),
                    ],
                  ),
                ),
                if (trailingTag != null) ...[
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x991C0B18),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: HypergridTheme.gold.withValues(alpha: 0.55),
                        width: 0.9,
                      ),
                    ),
                    child: Text(
                      trailingTag!,
                      style: const TextStyle(
                        color: HypergridTheme.goldBright,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _YinYangCursorPainter extends CustomPainter {
  _YinYangCursorPainter({required this.animation}) : super(repaint: animation);

  final Animation<double> animation;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.5;
    final r = size.width * 0.34;
    final t = animation.value * math.pi * 2;

    // Aura de llama carmesí detrás del taijitu
    final flamePaint = Paint()
      ..color = const Color(0xAAFF3B5C)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0);
    canvas.drawCircle(
      Offset(cx, cy),
      r + 2.5 + math.sin(t * 6) * 1.2,
      flamePaint,
    );

    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(t * 2.0);

    // Mitades blanco / carmesí oscuro
    final lightPaint = Paint()..color = HypergridTheme.parchment;
    final darkPaint = Paint()..color = const Color(0xFFB91C3B);
    final rect = Rect.fromCircle(center: Offset.zero, radius: r);
    canvas.drawArc(rect, -math.pi / 2, math.pi, true, lightPaint);
    canvas.drawArc(rect, math.pi / 2, math.pi, true, darkPaint);

    canvas.drawCircle(Offset(0, -r * 0.5), r * 0.5, lightPaint);
    canvas.drawCircle(Offset(0, r * 0.5), r * 0.5, darkPaint);

    canvas.drawCircle(Offset(0, -r * 0.5), r * 0.16, darkPaint);
    canvas.drawCircle(Offset(0, r * 0.5), r * 0.16, lightPaint);

    final rim = Paint()
      ..color = HypergridTheme.goldBright
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    canvas.drawCircle(Offset.zero, r, rim);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _YinYangCursorPainter oldDelegate) => false;
}

class _ShrineMenuAmbientPainter extends CustomPainter {
  _ShrineMenuAmbientPainter({required this.animation}) : super(repaint: animation);

  final Animation<double> animation;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    final angle = t * math.pi * 2;

    // 1) Círculo mágico mahoujin rotatorio detrás del título
    final titleCenter = Offset(size.width * 0.5, size.height * 0.19);
    _drawMahoujin(
      canvas,
      titleCenter,
      radius: math.min(size.width * 0.25, 102.0),
      rotation: angle,
      color: const Color(0x55E6B86A),
      accentColor: const Color(0x66FF3B5C),
    );

    // Segundo círculo mágico discreto en el flanco derecho
    _drawMahoujin(
      canvas,
      Offset(size.width * 0.90, size.height * 0.68),
      radius: 76.0,
      rotation: -angle * 0.75,
      color: const Color(0x44A855F7),
      accentColor: const Color(0x44E6B86A),
    );

    // 2) Orbes / cristales danmaku suaves por los márgenes
    _drawDanmakuAccent(canvas, size, angle);

    // 3) Pétalos de cerezo y talismanes ofuda flotantes
    _drawFloatingPetalsAndOfuda(canvas, size, t);

    // 4) Marco ornamental dorado japonés (doble línea + esquinas kōshi)
    _drawOrnateFrame(canvas, size);
  }

  void _drawMahoujin(
    Canvas canvas,
    Offset center, {
    required double radius,
    required double rotation,
    required Color color,
    required Color accentColor,
  }) {
    final ringPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final thinPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.drawCircle(center, radius, ringPaint);
    canvas.drawCircle(center, radius * 0.84, thinPaint);
    canvas.drawCircle(center, radius * 0.66, ringPaint);

    // Cuadrado y octógono sagrado contrarrotantes
    _drawPolygon(canvas, center, radius * 0.82, 4, rotation, thinPaint);
    _drawPolygon(
      canvas,
      center,
      radius * 0.82,
      4,
      rotation + math.pi / 4,
      thinPaint,
    );

    // Nodos rúnicos alrededor del anillo
    final dotPaint = Paint()..color = color;
    for (int i = 0; i < 8; i++) {
      final a = rotation + (math.pi * 2 * i) / 8;
      final p = Offset(
        center.dx + math.cos(a) * radius * 0.92,
        center.dy + math.sin(a) * radius * 0.92,
      );
      canvas.drawCircle(p, 3.0, dotPaint);
    }
  }

  void _drawPolygon(
    Canvas canvas,
    Offset c,
    double r,
    int sides,
    double rot,
    Paint paint,
  ) {
    final path = Path();
    for (int i = 0; i < sides; i++) {
      final a = rot + (math.pi * 2 * i) / sides;
      final px = c.dx + math.cos(a) * r;
      final py = c.dy + math.sin(a) * r;
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  void _drawDanmakuAccent(Canvas canvas, Size size, double angle) {
    final outerPaint = Paint()..style = PaintingStyle.fill;
    final corePaint = Paint()..color = const Color(0xEEFFFFFF);

    // Arco de orbes carmesí-dorados en la esquina superior izquierda
    for (int i = 0; i < 7; i++) {
      final frac = i / 6.0;
      final a = 0.25 + frac * 1.15 + math.sin(angle + i) * 0.04;
      final dist = 36.0 + frac * 78.0;
      final pos = Offset(18 + math.cos(a) * dist, 18 + math.sin(a) * dist);
      outerPaint.color = i.isEven
          ? const Color(0x88FF3B5C)
          : const Color(0x88FFD584);
      canvas.drawCircle(pos, 5.5, outerPaint);
      canvas.drawCircle(pos, 2.5, corePaint);
    }

    // Arco de cristales/orbes junto al mahoujin inferior derecho
    final c = Offset(size.width * 0.88, size.height * 0.72);
    for (int i = 0; i < 8; i++) {
      final a = angle * 0.8 + (math.pi * 2 * i) / 8;
      final pos = Offset(c.dx + math.cos(a) * 46, c.dy + math.sin(a) * 46);
      outerPaint.color = i.isEven
          ? const Color(0x88EC4899)
          : const Color(0x8867E8F9);
      canvas.drawCircle(pos, 4.8, outerPaint);
      canvas.drawCircle(pos, 2.1, corePaint);
    }
  }

  void _drawFloatingPetalsAndOfuda(Canvas canvas, Size size, double t) {
    final petalPaint = Paint()..color = const Color(0x77FFB6C8);
    for (int i = 0; i < 10; i++) {
      final seed = i * 0.137;
      final px = ((i * 0.19 + t * 0.25 + math.sin(t * 6.28 + i) * 0.04) % 1.0) *
          size.width;
      final py = ((seed + t * (0.55 + (i % 3) * 0.15)) % 1.0) * size.height;
      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(t * 4.0 + i * 0.9);
      canvas.drawOval(
        const Rect.fromLTWH(-4.5, -2.2, 9.0, 4.4),
        petalPaint,
      );
      canvas.restore();
    }

    // Dos pequeños talismanes ofuda suaves flotando en zonas libres
    final ofudaFill = Paint()..color = const Color(0x88F7E7CE);
    final ofudaBorder = Paint()
      ..color = const Color(0xAAD9264B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    for (final spec in [
      (0.84, 0.34, -0.32, 0.0),
      (0.14, 0.44, 0.28, 1.8),
    ]) {
      final ox = size.width * spec.$1;
      final oy = size.height * spec.$2 + math.sin(t * 6.28 + spec.$4) * 6.0;
      canvas.save();
      canvas.translate(ox, oy);
      canvas.rotate(spec.$3);
      const rect = Rect.fromLTWH(-6, -11, 12, 22);
      canvas.drawRect(rect, ofudaFill);
      canvas.drawRect(rect, ofudaBorder);
      canvas.drawLine(const Offset(0, -6), const Offset(0, 6), ofudaBorder);
      canvas.restore();
    }
  }

  void _drawOrnateFrame(Canvas canvas, Size size) {
    final outer = Paint()
      ..color = HypergridTheme.gold.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final inner = Paint()
      ..color = HypergridTheme.gold.withValues(alpha: 0.32)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;

    const m = 10.0;
    const m2 = 15.0;
    canvas.drawRect(
      Rect.fromLTRB(m, m, size.width - m, size.height - m),
      outer,
    );
    canvas.drawRect(
      Rect.fromLTRB(m2, m2, size.width - m2, size.height - m2),
      inner,
    );

    // Detalles geométricos en las 4 esquinas (patrón kōshi)
    const cLen = 18.0;
    for (final corner in [
      Offset(m, m),
      Offset(size.width - m, m),
      Offset(m, size.height - m),
      Offset(size.width - m, size.height - m),
    ]) {
      final sx = corner.dx < size.width * 0.5 ? 1.0 : -1.0;
      final sy = corner.dy < size.height * 0.5 ? 1.0 : -1.0;
      canvas.drawRect(
        Rect.fromPoints(
          corner,
          Offset(corner.dx + sx * cLen, corner.dy + sy * cLen),
        ),
        outer,
      );
      canvas.drawRect(
        Rect.fromPoints(
          Offset(corner.dx + sx * 5, corner.dy + sy * 5),
          Offset(corner.dx + sx * 12, corner.dy + sy * 12),
        ),
        outer,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ShrineMenuAmbientPainter oldDelegate) => false;
}
