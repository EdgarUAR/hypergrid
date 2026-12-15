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
                        const SizedBox(width: 8),
                        _PauseButton(onTap: onPause),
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
    return IgnorePointer(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xBB090F1F),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: themeColor.withValues(alpha: 0.5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${hud.bossName} · FASE ${hud.bossPhaseNumber}/${hud.bossTotalPhases}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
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
            const SizedBox(height: 5),
            // Barra segmentada en 6 fases (RF-16)
            Row(
              children: List.generate(hud.bossTotalPhases, (index) {
                final phaseNum = index + 1;
                double fill;
                if (phaseNum < hud.bossPhaseNumber) {
                  fill = 0.0;
                } else if (phaseNum > hud.bossPhaseNumber) {
                  fill = 1.0;
                } else {
                  fill = hud.bossHpRatio;
                }
                final isSpellSegment = phaseNum.isEven;
                final barColor =
                    isSpellSegment ? const Color(0xFFFF2A85) : themeColor;

                return Expanded(
                  child: Container(
                    height: 6,
                    margin: EdgeInsets.only(
                      right: index == hud.bossTotalPhases - 1 ? 0 : 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white12,
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: fill.clamp(0.0, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            color: barColor,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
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

class _PauseButton extends StatelessWidget {
  const _PauseButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xCC0E162B),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: Colors.white24),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: const SizedBox(
          width: 38,
          height: 38,
          child: Icon(Icons.pause, color: Colors.white, size: 20),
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
