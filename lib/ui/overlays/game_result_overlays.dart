import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../domain/models/save_data.dart';
import '../../game/hud_snapshot.dart';

/// Overlays modales de Pausa (con submenú de Ajustes), Victoria y Game Over (RF-04, RF-17).
class GameModalOverlay extends StatefulWidget {
  const GameModalOverlay({
    super.key,
    required this.hud,
    required this.settings,
    required this.onSettingsChanged,
    required this.onResume,
    required this.onRestart,
    required this.onNextStage,
    required this.onExitToMenu,
  });

  final HudSnapshot hud;
  final SettingsData settings;
  final ValueChanged<SettingsData> onSettingsChanged;
  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onNextStage;
  final VoidCallback onExitToMenu;

  @override
  State<GameModalOverlay> createState() => _GameModalOverlayState();
}

class _GameModalOverlayState extends State<GameModalOverlay> {
  bool _showingSettings = false;

  @override
  void didUpdateWidget(covariant GameModalOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hud.playState != GamePlayState.paused && _showingSettings) {
      _showingSettings = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hud = widget.hud;
    if (hud.playState == GamePlayState.playing) {
      return const SizedBox.shrink();
    }

    final isPaused = hud.playState == GamePlayState.paused;
    final inSettingsSubmenu = isPaused && _showingSettings;

    final (title, subtitle, accent) = inSettingsSubmenu
        ? (
            'AJUSTES',
            'Cambios aplicados al instante',
            HypergridTheme.cyan,
          )
        : switch (hud.playState) {
            GamePlayState.paused => (
                'PAUSA',
                '${hud.sectorName} · ${hud.stageTitle}',
                HypergridTheme.cyan,
              ),
            GamePlayState.stageClear => (
                'ESCENARIO COMPLETADO',
                '${hud.bossName} derrotado',
                HypergridTheme.emerald,
              ),
            GamePlayState.finalVictory => (
                'HYPERGRID LIBERADO',
                'Has derrotado a ${hud.bossName} y completado los 6 sectores',
                HypergridTheme.amber,
              ),
            GamePlayState.gameOver => (
                'GAME OVER',
                'Sin vidas restantes en ${hud.sectorName}',
                HypergridTheme.danger,
              ),
            GamePlayState.playing => ('', '', HypergridTheme.cyan),
          };

    return Container(
      color: const Color(0xCC040710),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(20),
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 344),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: HypergridTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: accent, width: 1.8),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.22),
                  blurRadius: 24,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: accent,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: HypergridTheme.textMuted,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 16),
                if (inSettingsSubmenu) ...[
                  _QuickSliderRow(
                    label: 'Música',
                    valueLabel: '${(widget.settings.musicVolume * 100).round()} %',
                    value: widget.settings.musicVolume,
                    min: 0.0,
                    max: 1.0,
                    accent: HypergridTheme.magenta,
                    onChanged: (v) => widget.onSettingsChanged(
                      widget.settings.copyWith(musicVolume: v),
                    ),
                  ),
                  _QuickSliderRow(
                    label: 'SFX',
                    valueLabel: '${(widget.settings.sfxVolume * 100).round()} %',
                    value: widget.settings.sfxVolume,
                    min: 0.0,
                    max: 1.0,
                    accent: HypergridTheme.amber,
                    onChanged: (v) => widget.onSettingsChanged(
                      widget.settings.copyWith(sfxVolume: v),
                    ),
                  ),
                  _QuickSliderRow(
                    label: 'Sensibilidad',
                    valueLabel:
                        '${widget.settings.touchSensitivity.toStringAsFixed(2)}×',
                    value: widget.settings.touchSensitivity,
                    min: SettingsData.minSensitivity,
                    max: SettingsData.maxSensitivity,
                    accent: HypergridTheme.cyan,
                    onChanged: (v) => widget.onSettingsChanged(
                      widget.settings.copyWith(touchSensitivity: v),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _OverlayButton(
                    label: 'VOLVER A PAUSA',
                    color: HypergridTheme.cyan,
                    filled: true,
                    onPressed: () => setState(() => _showingSettings = false),
                  ),
                ] else ...[
                  if (isPaused)
                    _StatRow(
                      'Tramo actual',
                      hud.bossActive ? 'Jefe: ${hud.bossName}' : 'Oleadas',
                    ),
                  _StatRow('Dificultad', hud.difficulty.label),
                  if (isPaused)
                    _StatRow('Vidas / Bombas', '${hud.lives} / ${hud.bombs}'),
                  _StatRow('Puntaje', '${hud.score}'),
                  _StatRow('Graze', '${hud.graze}'),
                  if (!isPaused)
                    _StatRow(
                      'Spell Cards capturadas',
                      '${hud.spellCardsCaptured}/3',
                    ),
                  if (hud.isNewHighScore && !isPaused) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: HypergridTheme.amber.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: HypergridTheme.amber),
                      ),
                      child: const Text(
                        '¡NUEVO RÉCORD LOCAL!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: HypergridTheme.amber,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  if (isPaused) ...[
                    _OverlayButton(
                      label: 'REANUDAR',
                      color: HypergridTheme.cyan,
                      filled: true,
                      onPressed: widget.onResume,
                    ),
                    const SizedBox(height: 10),
                    _OverlayButton(
                      label: 'AJUSTES',
                      color: HypergridTheme.cyan,
                      filled: false,
                      onPressed: () => setState(() => _showingSettings = true),
                    ),
                  ],
                  if (hud.playState == GamePlayState.stageClear)
                    _OverlayButton(
                      label: 'SIGUIENTE ESCENARIO (${hud.stageNumber + 1}/6)',
                      color: HypergridTheme.emerald,
                      filled: true,
                      onPressed: widget.onNextStage,
                    ),
                  if (hud.playState != GamePlayState.stageClear) ...[
                    if (isPaused) const SizedBox(height: 10),
                    _OverlayButton(
                      label: 'REINTENTAR ESCENARIO',
                      color: HypergridTheme.amber,
                      filled: hud.playState == GamePlayState.gameOver,
                      onPressed: widget.onRestart,
                    ),
                  ],
                  const SizedBox(height: 10),
                  _OverlayButton(
                    label: 'VOLVER AL MENÚ',
                    color: Colors.white54,
                    filled: false,
                    onPressed: widget.onExitToMenu,
                  ),
                  if (isPaused) ...[
                    const SizedBox(height: 12),
                    const Text(
                      '2.º dedo: mantener FOCUS · Doble toque 2.º dedo: BOMBA',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: HypergridTheme.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickSliderRow extends StatelessWidget {
  const _QuickSliderRow({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.accent,
    required this.onChanged,
  });

  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final Color accent;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              valueLabel,
              style: TextStyle(
                color: accent,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 3.0,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7.5),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
          ),
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            activeColor: accent,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: HypergridTheme.textMuted,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _OverlayButton extends StatelessWidget {
  const _OverlayButton({
    required this.label,
    required this.color,
    required this.filled,
    required this.onPressed,
  });

  final String label;
  final Color color;
  final bool filled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: filled
          ? ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: const Color(0xFF060913),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: onPressed,
              child: Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.0,
                ),
              ),
            )
          : OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: color,
                side: BorderSide(color: color),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: onPressed,
              child: Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                ),
              ),
            ),
    );
  }
}
