import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../game/hud_snapshot.dart';
import '../formatters/score_formatter.dart';

/// HUD flotante minimalista en español estilo Touhou/Crimson Shrine sin botones inferiores (MNT-03, MNT-05, MNT-07).
class GameHudOverlay extends StatelessWidget {
  const GameHudOverlay({
    super.key,
    required this.hudNotifier,
    required this.onPause,
  });

  final ValueNotifier<HudSnapshot> hudNotifier;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<HudSnapshot>(
      valueListenable: hudNotifier,
      builder: (context, hud, _) {
        final themeColor = Color(hud.themeColorArgb);
        return SafeArea(
          child: Stack(
            children: [
              // Zona superior flotante (sin bloquear arrastre salvo el medallón de Pausa)
              Positioned(
                top: 6,
                left: 12,
                right: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: hud.bossActive
                              ? _BossHeaderBar(hud: hud, themeColor: themeColor)
                              : _WaveHeaderBar(hud: hud, themeColor: themeColor),
                        ),
                        if (hud.playState == GamePlayState.playing) ...[
                          const SizedBox(width: 8),
                          _PauseButton(
                            accentColor: themeColor,
                            onTap: onPause,
                          ),
                        ],
                      ],
                    ),
                    if (hud.bossActive && hud.bossIsSpellCard) ...[
                      const SizedBox(height: 4),
                      IgnorePointer(
                        child: Text(
                          'SPELL CARD: ${hud.bossPhaseTitle}',
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'serif',
                            color: HypergridTheme.goldBright,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                            shadows: [
                              Shadow(
                                color: Colors.black,
                                blurRadius: 8,
                                offset: Offset(0, 1),
                              ),
                              Shadow(color: Colors.black, blurRadius: 4),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    // Telemetría flotante estilo mockup en español
                    IgnorePointer(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Columna izquierda: PUNTAJE, VIDAS, BOMBAS
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                RichText(
                                  text: TextSpan(
                                    style: const TextStyle(
                                      fontFamily: 'serif',
                                      shadows: [
                                        Shadow(
                                          color: Colors.black,
                                          blurRadius: 6,
                                          offset: Offset(0, 1),
                                        ),
                                      ],
                                    ),
                                    children: [
                                      const TextSpan(
                                        text: 'PUNTAJE: ',
                                        style: TextStyle(
                                          color: HypergridTheme.gold,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      TextSpan(
                                        text: formatScore(hud.score),
                                        style: const TextStyle(
                                          color: HypergridTheme.parchment,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w900,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    const Text(
                                      'VIDAS: ',
                                      style: TextStyle(
                                        fontFamily: 'serif',
                                        color: HypergridTheme.gold,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        shadows: [
                                          Shadow(
                                            color: Colors.black,
                                            blurRadius: 6,
                                          ),
                                        ],
                                      ),
                                    ),
                                    _ResourcePips(
                                      icon: Icons.star_rounded,
                                      color: HypergridTheme.goldBright,
                                      count: hud.lives,
                                      maxCount: hud.lives > 3 ? hud.lives : 3,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    const Text(
                                      'BOMBAS: ',
                                      style: TextStyle(
                                        fontFamily: 'serif',
                                        color: HypergridTheme.gold,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        shadows: [
                                          Shadow(
                                            color: Colors.black,
                                            blurRadius: 6,
                                          ),
                                        ],
                                      ),
                                    ),
                                    _ResourcePips(
                                      icon: Icons.auto_awesome,
                                      color: HypergridTheme.amber,
                                      count: hud.bombs,
                                      maxCount: hud.bombs > 3 ? hud.bombs : 3,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          // Columna derecha: ACTO, PODER, GRAZE, FOCUS
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${hud.sectorName} · ${hud.difficulty.label.toUpperCase()}',
                                style: TextStyle(
                                  fontFamily: 'serif',
                                  color: themeColor,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.5,
                                  shadows: const [
                                    Shadow(
                                      color: Colors.black,
                                      blurRadius: 6,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'PODER: ${hud.power.toStringAsFixed(2)} / 4.00',
                                style: const TextStyle(
                                  fontFamily: 'serif',
                                  color: HypergridTheme.parchment,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                  shadows: [
                                    Shadow(
                                      color: Colors.black,
                                      blurRadius: 6,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'GRAZE: ${hud.graze}  ·  x${hud.comboMultiplier.toStringAsFixed(1)}',
                                style: const TextStyle(
                                  fontFamily: 'serif',
                                  color: HypergridTheme.goldBright,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                  shadows: [
                                    Shadow(
                                      color: Colors.black,
                                      blurRadius: 6,
                                    ),
                                  ],
                                ),
                              ),
                              if (hud.isArcade) ...[
                                const SizedBox(height: 3),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 1.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: HypergridTheme.gold
                                        .withValues(alpha: 0.20),
                                    borderRadius: BorderRadius.circular(5),
                                    border: Border.all(
                                      color: HypergridTheme.goldBright,
                                      width: 0.8,
                                    ),
                                  ),
                                  child: const Text(
                                    'MODO ARCADE',
                                    style: TextStyle(
                                      fontFamily: 'serif',
                                      color: HypergridTheme.goldBright,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                              ],
                              if (hud.isFocused) ...[
                                const SizedBox(height: 3),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: HypergridTheme.gold
                                        .withValues(alpha: 0.25),
                                    borderRadius: BorderRadius.circular(5),
                                    border: Border.all(
                                      color: HypergridTheme.goldBright,
                                      width: 1.0,
                                    ),
                                  ),
                                  child: const Text(
                                    'FOCUS',
                                    style: TextStyle(
                                      fontFamily: 'serif',
                                      color: HypergridTheme.goldBright,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.9,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Secuencia animada Cut-in al declarar una Spell Card (MNT-14)
              if (hud.spellCutInProgress > 0.0 &&
                  hud.playState == GamePlayState.playing)
                Positioned(
                  top: 112,
                  left: 0,
                  right: 0,
                  child: _SpellCardCutInBanner(
                    hud: hud,
                    themeColor: themeColor,
                  ),
                ),

              // Banner central superior de alertas (WARNING / PODER / BOMBA / MINI-JEFE)
              if (hud.bannerText != null &&
                  hud.spellCutInProgress <= 0.0 &&
                  hud.playState == GamePlayState.playing)
                Positioned(
                  top: 132,
                  left: 20,
                  right: 20,
                  child: IgnorePointer(
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xCC150714),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: hud.bossWarningActive
                                ? HypergridTheme.crimsonGlow
                                : HypergridTheme.gold,
                            width: 1.3,
                          ),
                        ),
                        child: Text(
                          hud.bannerText!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'serif',
                            color: hud.bossWarningActive
                                ? const Color(0xFFFF6B81)
                                : HypergridTheme.parchment,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

              // Monitor opcional de rendimiento FPS + proyectiles activos (MNT-16)
              if (hud.showFps && hud.playState == GamePlayState.playing)
                Positioned(
                  bottom: 8,
                  left: 10,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xB80E0512),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: HypergridTheme.gold.withValues(alpha: 0.45),
                          width: 0.9,
                        ),
                      ),
                      child: Text(
                        '${hud.fps.round()} FPS · ${hud.activeEnemyBullets} balas',
                        style: const TextStyle(
                          color: HypergridTheme.goldBright,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SpellCardCutInBanner extends StatelessWidget {
  const _SpellCardCutInBanner({
    required this.hud,
    required this.themeColor,
  });

  final HudSnapshot hud;
  final Color themeColor;

  @override
  Widget build(BuildContext context) {
    final p = hud.spellCutInProgress.clamp(0.0, 1.0);
    // Entrada deslizante desde la derecha (0..0.20), estable (0.20..0.78), salida izquierda (0.78..1.0)
    final double slideX;
    final double opacity;
    if (p < 0.20) {
      final t = p / 0.20;
      final eased = 1.0 - (1.0 - t) * (1.0 - t);
      slideX = (1.0 - eased) * 140.0;
      opacity = eased;
    } else if (p > 0.78) {
      final t = ((p - 0.78) / 0.22).clamp(0.0, 1.0);
      slideX = -t * 110.0;
      opacity = 1.0 - t;
    } else {
      slideX = 0.0;
      opacity = 1.0;
    }

    return IgnorePointer(
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(slideX, 0),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  const Color(0xEC1A0614),
                  HypergridTheme.crimson.withValues(alpha: 0.88),
                  const Color(0xD8140512),
                ],
              ),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: HypergridTheme.goldBright, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: themeColor.withValues(alpha: 0.45),
                  blurRadius: 18,
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0x990D0410),
                    border: Border.all(
                      color: HypergridTheme.gold,
                      width: 1.4,
                    ),
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/sprites/boss_${hud.stageNumber}.png',
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => Icon(
                        Icons.auto_awesome,
                        color: themeColor,
                        size: 26,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'SPELL CARD DECLARADA',
                        style: TextStyle(
                          fontFamily: 'serif',
                          color: HypergridTheme.goldBright,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        hud.bossName,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'serif',
                          color: themeColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                        ),
                      ),
                      Text(
                        '«${hud.spellCutInTitle}»',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'serif',
                          color: HypergridTheme.parchment,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BossHeaderBar extends StatelessWidget {
  const _BossHeaderBar({required this.hud, required this.themeColor});

  final HudSnapshot hud;
  final Color themeColor;

  @override
  Widget build(BuildContext context) {
    final barColor =
        hud.bossIsSpellCard ? HypergridTheme.crimsonGlow : themeColor;
    final fill = hud.bossHpRatio.clamp(0.0, 1.0);

    return IgnorePointer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'JEFE: ${hud.bossName}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'serif',
                    color: HypergridTheme.parchment,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.9,
                    shadows: [
                      Shadow(
                        color: Colors.black,
                        blurRadius: 8,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
              if (hud.bossRefilling) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: HypergridTheme.gold.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: HypergridTheme.goldBright,
                      width: 0.8,
                    ),
                  ),
                  child: const Text(
                    'RECARGANDO',
                    style: TextStyle(
                      color: HypergridTheme.goldBright,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ],
              Text(
                '${hud.bossTimerSec.ceil()}s',
                style: TextStyle(
                  fontFamily: 'serif',
                  color: hud.bossTimerSec <= 10
                      ? HypergridTheme.crimsonGlow
                      : HypergridTheme.goldBright,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  shadows: const [
                    Shadow(color: Colors.black, blurRadius: 6),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          // Barra única con marco dorado y puntas de diamante (Opción 2 sin /6)
          SizedBox(
            height: 14,
            child: CustomPaint(
              painter: _DiamondBossBarPainter(
                fillRatio: fill,
                barColor: barColor,
                refilling: hud.bossRefilling,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DiamondBossBarPainter extends CustomPainter {
  const _DiamondBossBarPainter({
    required this.fillRatio,
    required this.barColor,
    required this.refilling,
  });

  final double fillRatio;
  final Color barColor;
  final bool refilling;

  @override
  void paint(Canvas canvas, Size size) {
    const capRadius = 5.5;
    final leftX = capRadius;
    final rightX = size.width - capRadius;
    final trackRect = Rect.fromLTRB(leftX, 3.0, rightX, size.height - 3.0);

    // Pista oscura
    canvas.drawRect(trackRect, Paint()..color = const Color(0xAA120612));

    // Relleno degradado carmesí-dorado
    final fillW = trackRect.width * fillRatio.clamp(0.0, 1.0);
    if (fillW > 0.5) {
      final fillRect = Rect.fromLTWH(
        trackRect.left,
        trackRect.top,
        fillW,
        trackRect.height,
      );
      final fillPaint = Paint()
        ..shader = LinearGradient(
          colors: [
            barColor,
            refilling ? HypergridTheme.goldBright : HypergridTheme.gold,
          ],
        ).createShader(fillRect);
      canvas.drawRect(fillRect, fillPaint);
    }

    // Marco dorado fino
    final borderPaint = Paint()
      ..color = refilling ? HypergridTheme.goldBright : HypergridTheme.gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawRect(trackRect, borderPaint);

    // Puntas de diamante doradas en ambos extremos (como el mockup)
    final diamondFill = Paint()..color = HypergridTheme.goldBright;
    final cy = size.height * 0.5;
    for (final cx in [leftX, rightX]) {
      final dPath = Path()
        ..moveTo(cx, cy - capRadius)
        ..lineTo(cx + capRadius, cy)
        ..lineTo(cx, cy + capRadius)
        ..lineTo(cx - capRadius, cy)
        ..close();
      canvas.drawPath(dPath, diamondFill);
      canvas.drawPath(dPath, borderPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _DiamondBossBarPainter oldDelegate) {
    return oldDelegate.fillRatio != fillRatio ||
        oldDelegate.barColor != barColor ||
        oldDelegate.refilling != refilling;
  }
}

class _WaveHeaderBar extends StatelessWidget {
  const _WaveHeaderBar({required this.hud, required this.themeColor});

  final HudSnapshot hud;
  final Color themeColor;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${hud.sectorName} · ${hud.stageTitle}',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'serif',
              color: HypergridTheme.parchment,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              shadows: [
                Shadow(
                  color: Colors.black,
                  blurRadius: 8,
                  offset: Offset(0, 1),
                ),
              ],
            ),
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: hud.waveProgress,
              minHeight: 4,
              backgroundColor: const Color(0x77160816),
              valueColor: AlwaysStoppedAnimation<Color>(themeColor),
            ),
          ),
        ],
      ),
    );
  }
}

/// Medallón de pausa Opción A integrado en esquina superior derecha (`46×46`).
class _PauseButton extends StatelessWidget {
  const _PauseButton({required this.accentColor, required this.onTap});

  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Pausar partida',
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => onTap(),
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: const Color(0xBB1A0A18),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: HypergridTheme.gold,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: accentColor.withValues(alpha: 0.25),
                blurRadius: 8,
              ),
            ],
          ),
          child: const Icon(
            Icons.pause_rounded,
            color: HypergridTheme.goldBright,
            size: 25,
          ),
        ),
      ),
    );
  }
}

class _ResourcePips extends StatelessWidget {
  const _ResourcePips({
    required this.icon,
    required this.color,
    required this.count,
    required this.maxCount,
  });

  final IconData icon;
  final Color color;
  final int count;
  final int maxCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(maxCount, (i) {
        final filled = i < count;
        return Padding(
          padding: const EdgeInsets.only(right: 1.5),
          child: Icon(
            icon,
            size: 14,
            color: filled ? color : Colors.white24,
            shadows: const [
              Shadow(color: Colors.black, blurRadius: 4),
            ],
          ),
        );
      }),
    );
  }
}
