import 'package:material_ui/material_ui.dart';

import '../../game/hud_snapshot.dart';

/// HUD reactivo y botones dedicados multitouch de FOCUS y BOMB (RF-07, RF-08, RF-16, D-04).
class GameHudOverlay extends StatelessWidget {
  const GameHudOverlay({
    super.key,
    required this.hudNotifier,
    required this.onPause,
    required this.onToggleFocus,
    required this.onTriggerBomb,
  });

  final ValueNotifier<HudSnapshot> hudNotifier;
  final VoidCallback onPause;
  final VoidCallback onToggleFocus;
  final VoidCallback onTriggerBomb;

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

              // Cuenta regresiva 3 · 2 · 1 al reanudar desde pausa (MNT-03)
              if (hud.playState == GamePlayState.resuming)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Container(
                      color: const Color(0x88040710),
                      alignment: Alignment.center,
                      child: Container(
                        width: 150,
                        height: 150,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xDD091124),
                          border: Border.all(color: themeColor, width: 2.6),
                          boxShadow: [
                            BoxShadow(
                              color: themeColor.withValues(alpha: 0.42),
                              blurRadius: 24,
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${hud.resumeCountdown}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 54,
                                fontWeight: FontWeight.w900,
                                height: 1.0,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'PREPÁRATE',
                              style: TextStyle(
                                color: themeColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

              // Botón dedicado FOCUS (esquina inferior izquierda, interruptor toggle)
              if (hud.playState == GamePlayState.playing)
                Positioned(
                  left: 14,
                  bottom: 14,
                  child: _TactileActionButton(
                    label: 'FOCUS',
                    sublabel: hud.isFocused ? 'ON' : 'OFF',
                    accentColor: const Color(0xFF00F0FF),
                    highlighted: hud.isFocused,
                    enabled: true,
                    onTap: onToggleFocus,
                  ),
                ),

              // Botón dedicado BOMB (esquina inferior derecha, multitouch)
              if (hud.playState == GamePlayState.playing)
                Positioned(
                  right: 14,
                  bottom: 14,
                  child: _TactileActionButton(
                    label: 'BOMB',
                    sublabel: 'x${hud.bombs}',
                    accentColor: const Color(0xFFFF2A85),
                    highlighted: hud.bombs > 0,
                    enabled: hud.bombs > 0,
                    onTap: onTriggerBomb,
                  ),
                ),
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

/// Botón táctil de respuesta inmediata en `onPointerDown` para multitouch limpio (RNF-03).
class _TactileActionButton extends StatelessWidget {
  const _TactileActionButton({
    required this.label,
    required this.sublabel,
    required this.accentColor,
    required this.highlighted,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final String sublabel;
  final Color accentColor;
  final bool highlighted;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor = enabled
        ? (highlighted ? accentColor : accentColor.withValues(alpha: 0.55))
        : Colors.white24;
    final bgColor = highlighted && enabled
        ? accentColor.withValues(alpha: 0.28)
        : const Color(0xAA090F1F);

    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: enabled ? (_) => onTap() : null,
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: bgColor,
          border: Border.all(color: borderColor, width: highlighted ? 2.4 : 1.5),
          boxShadow: highlighted && enabled
              ? [
                  BoxShadow(
                    color: accentColor.withValues(alpha: 0.35),
                    blurRadius: 12,
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                color: enabled ? Colors.white : Colors.white38,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.9,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              sublabel,
              style: TextStyle(
                color: enabled ? accentColor : Colors.white24,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
