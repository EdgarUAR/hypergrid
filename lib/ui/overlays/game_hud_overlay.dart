import 'package:material_ui/material_ui.dart';

import '../../game/hud_snapshot.dart';

/// HUD reactivo superior sin botones inferiores (controles por gestos Opción 2, MNT-05).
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
              // Franja superior del HUD (no bloquea arrastre salvo botón Pausa)
              Positioned(
                top: 6,
                left: 10,
                right: 10,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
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
                    const SizedBox(height: 6),
                    IgnorePointer(
                      child: Row(
                        children: [
                          _ResourcePips(
                            icon: Icons.favorite,
                            color: const Color(0xFFFF3355),
                            count: hud.lives,
                            maxCount: 3,
                          ),
                          const SizedBox(width: 10),
                          _ResourcePips(
                            icon: Icons.auto_awesome,
                            color: const Color(0xFFFFB000),
                            count: hud.bombs,
                            maxCount: 3,
                          ),
                          const Spacer(),
                          if (hud.isFocused) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              margin: const EdgeInsets.only(right: 6),
                              decoration: BoxDecoration(
                                color: const Color(0x3300F0FF),
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(
                                  color: const Color(0xFF00F0FF),
                                  width: 1.0,
                                ),
                              ),
                              child: const Text(
                                'FOCUS',
                                style: TextStyle(
                                  color: Color(0xFF00F0FF),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                          ],
                          _MetricBadge(
                            label: 'GRZ',
                            value: '${hud.graze}',
                            color: const Color(0xFF00F0FF),
                          ),
                          const SizedBox(width: 6),
                          _MetricBadge(
                            label: 'x${hud.comboMultiplier.toStringAsFixed(1)}',
                            value: _formatScore(hud.score),
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                    if (hud.bossActive && hud.bossIsSpellCard) ...[
                      const SizedBox(height: 6),
                      IgnorePointer(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xCC140920),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: themeColor.withValues(alpha: 0.75),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.bolt, size: 14, color: themeColor),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'SPELL CARD · ${hud.bossPhaseTitle}',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                              ),
                              Text(
                                hud.difficulty.label.toUpperCase(),
                                style: TextStyle(
                                  color: themeColor,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Banner central superior de alertas (WARNING / SPELL CARD / BONUS)
              if (hud.bannerText != null &&
                  hud.playState == GamePlayState.playing)
                Positioned(
                  top: 118,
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
                          color: const Color(0xCC070C1A),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: hud.bossWarningActive
                                ? const Color(0xFFFF3355)
                                : themeColor,
                            width: 1.4,
                          ),
                        ),
                        child: Text(
                          hud.bannerText!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: hud.bossWarningActive
                                ? const Color(0xFFFF5577)
                                : Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

              // Sin botones inferiores: FOCUS y BOMB se controlan por gestos multitouch (MNT-05)
            ],
          ),
        );
      },
    );
  }

  static String _formatScore(int score) {
    final s = score.toString().padLeft(7, '0');
    return s;
  }
}

class _BossHeaderBar extends StatelessWidget {
  const _BossHeaderBar({required this.hud, required this.themeColor});

  final HudSnapshot hud;
  final Color themeColor;

  @override
  Widget build(BuildContext context) {
    final barColor =
        hud.bossIsSpellCard ? const Color(0xFFFF2A85) : themeColor;
    final fill = hud.bossHpRatio.clamp(0.0, 1.0);

    return IgnorePointer(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xBB090F1F),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: hud.bossRefilling
                ? Colors.white.withValues(alpha: 0.85)
                : barColor.withValues(alpha: 0.65),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    hud.bossName,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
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
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: Colors.white70, width: 0.8),
                    ),
                    child: const Text(
                      'RECARGANDO',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ] else if (hud.bossIsSpellCard) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    margin: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF2A85).withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: const Color(0xFFFF2A85),
                        width: 0.8,
                      ),
                    ),
                    child: const Text(
                      'SPELL',
                      style: TextStyle(
                        color: Color(0xFFFF85C0),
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
                    color: hud.bossTimerSec <= 10
                        ? const Color(0xFFFF3355)
                        : const Color(0xFFFFB000),
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            // Barra única de la fase actual (Opción 2: se vacía y se rellena al cambiar de fase)
            Container(
              height: 10,
              decoration: BoxDecoration(
                color: Colors.white12,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: hud.bossRefilling
                      ? Colors.white70
                      : barColor.withValues(alpha: 0.45),
                  width: 0.9,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: fill,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            barColor.withValues(alpha: 0.85),
                            hud.bossRefilling ? Colors.white : barColor,
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: barColor.withValues(alpha: 0.5),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WaveHeaderBar extends StatelessWidget {
  const _WaveHeaderBar({required this.hud, required this.themeColor});

  final HudSnapshot hud;
  final Color themeColor;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xAA090F1F),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: themeColor.withValues(alpha: 0.4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${hud.sectorName} · ${hud.stageTitle}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                Text(
                  hud.difficulty.label.toUpperCase(),
                  style: TextStyle(
                    color: themeColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: hud.waveProgress,
                minHeight: 4,
                backgroundColor: Colors.white12,
                valueColor: AlwaysStoppedAnimation<Color>(themeColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Botón de pausa Opción A: esquina superior derecha 46×46 neón con respuesta multitouch.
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
            color: const Color(0xCC0A1328),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: accentColor, width: 1.8),
            boxShadow: [
              BoxShadow(
                color: accentColor.withValues(alpha: 0.30),
                blurRadius: 10,
              ),
            ],
          ),
          child: const Icon(
            Icons.pause_rounded,
            color: Colors.white,
            size: 26,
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
          padding: const EdgeInsets.only(right: 2),
          child: Icon(
            icon,
            size: 16,
            color: filled ? color : Colors.white24,
          ),
        );
      }),
    );
  }
}

class _MetricBadge extends StatelessWidget {
  const _MetricBadge({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xAA090F1F),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label ',
            style: TextStyle(
              color: color.withValues(alpha: 0.78),
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
