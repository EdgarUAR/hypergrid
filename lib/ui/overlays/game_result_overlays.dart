import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../domain/models/save_data.dart';
import '../../game/hud_snapshot.dart';
import '../formatters/score_formatter.dart';
import '../widgets/shrine_chrome.dart';

/// Overlays modales de Pausa (con submenú de Ajustes), Victoria y Game Over (RF-04, RF-17, MNT-04, MNT-06, MNT-18).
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
    if (hud.playState == GamePlayState.playing ||
        hud.playState == GamePlayState.dialogue) {
      return const SizedBox.shrink();
    }

    final isPaused = hud.playState == GamePlayState.paused;
    final inSettingsSubmenu = isPaused && _showingSettings;
    final isArcade = hud.isArcade;
    final isSpellPractice = hud.isSpellPractice;

    final (title, subtitle, accent) = inSettingsSubmenu
        ? (
            'AJUSTES',
            'Cambios aplicados al instante',
            HypergridTheme.gold,
          )
        : switch (hud.playState) {
            GamePlayState.paused => (
                'PAUSA',
                isSpellPractice
                    ? '${hud.bossName} · ${hud.bossPhaseTitle}'
                    : '${hud.sectorName} · ${hud.stageTitle}',
                HypergridTheme.gold,
              ),
            GamePlayState.stageClear => isSpellPractice
                ? (
                    '¡SPELL CARD DOMINADA!',
                    '${hud.bossName} · ${hud.bossPhaseTitle}',
                    HypergridTheme.goldBright,
                  )
                : (
                    isArcade ? 'ACTO COMPLETADO' : 'ESCENARIO COMPLETADO',
                    isArcade
                        ? '${hud.bossName} derrotado · Recursos conservados'
                        : '${hud.bossName} derrotado',
                    HypergridTheme.emerald,
                  ),
            GamePlayState.finalVictory => (
                isArcade ? '¡ARCADE 1CC COMPLETADO!' : 'HYPERGRID LIBERADO',
                isArcade
                    ? 'Purificaste los 6 santuarios en una sola corrida'
                    : 'Has derrotado a ${hud.bossName} y purificado los 6 santuarios',
                HypergridTheme.goldBright,
              ),
            GamePlayState.gameOver => isSpellPractice
                ? (
                    'SPELL CARD FALLIDA',
                    '${hud.bossName} · ${hud.bossPhaseTitle}',
                    HypergridTheme.danger,
                  )
                : (
                    isArcade ? 'FIN DE CORRIDA ARCADE' : 'GAME OVER',
                    isArcade
                        ? 'Caíste en ${hud.sectorName} · Sin créditos'
                        : 'Sin vidas restantes en ${hud.sectorName}',
                    HypergridTheme.danger,
                  ),
            GamePlayState.playing ||
            GamePlayState.dialogue =>
              ('', '', HypergridTheme.gold),
          };

    final portraitAsset = (hud.playState == GamePlayState.stageClear ||
            isSpellPractice)
        ? 'assets/images/sprites/boss_${hud.stageNumber}.png'
        : hud.character.spriteAsset;

    return Container(
      color: const Color(0xDC07030A),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(20),
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 350),
          child: ShrinePanel(
            accent: accent,
            highlighted: true,
            borderRadius: 16,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!inSettingsSubmenu) ...[
                  Center(
                    child: ShrinePortraitMedallion(
                      assetPath: portraitAsset,
                      accent: accent,
                      size: 56,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                ShaderMask(
                  shaderCallback: (bounds) => LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      HypergridTheme.parchment,
                      accent,
                    ],
                  ).createShader(bounds),
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'serif',
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: HypergridTheme.textMuted,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 10),
                ShrineOrnamentDivider(accent: accent),
                const SizedBox(height: 12),
                if (inSettingsSubmenu) ...[
                  _QuickSliderRow(
                    label: 'Música',
                    valueLabel:
                        '${(widget.settings.musicVolume * 100).round()} %',
                    value: widget.settings.musicVolume,
                    min: 0.0,
                    max: 1.0,
                    accent: HypergridTheme.crimsonGlow,
                    onChanged: (v) => widget.onSettingsChanged(
                      widget.settings.copyWith(musicVolume: v),
                    ),
                  ),
                  _QuickSliderRow(
                    label: 'SFX',
                    valueLabel:
                        '${(widget.settings.sfxVolume * 100).round()} %',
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
                    accent: HypergridTheme.gold,
                    onChanged: (v) => widget.onSettingsChanged(
                      widget.settings.copyWith(touchSensitivity: v),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _OverlayButton(
                    label: 'VOLVER A PAUSA',
                    color: HypergridTheme.gold,
                    filled: true,
                    onPressed: () => setState(() => _showingSettings = false),
                  ),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x660B040D),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: HypergridTheme.gold.withValues(alpha: 0.22),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isPaused) ...[
                          _StatRow(
                            'Modo',
                            isSpellPractice
                                ? 'Práctica de Spell Card'
                                : (isArcade
                                    ? 'Arcade (Sin créditos)'
                                    : 'Campaña'),
                          ),
                          _StatRow(
                            'Tramo actual',
                            hud.bossActive ? 'Jefe: ${hud.bossName}' : 'Oleadas',
                          ),
                        ],
                        _StatRow('Personaje', hud.character.name),
                        _StatRow('Dificultad', hud.difficulty.label),
                        if (isPaused)
                          _StatRow(
                            'Vidas / Bombas',
                            '${hud.lives} / ${hud.bombs}',
                          ),
                        _StatRow('Puntaje', formatScore(hud.score)),
                        _StatRow('Graze', '${hud.graze}'),
                        if (!isPaused)
                          isSpellPractice
                              ? _StatRow(
                                  'Resultado',
                                  hud.playState == GamePlayState.stageClear
                                      ? 'Capturada'
                                      : 'No capturada',
                                )
                              : _StatRow(
                                  'Spell Cards capturadas',
                                  isArcade
                                      ? '${hud.spellCardsCaptured}/18'
                                      : '${hud.spellCardsCaptured}/3',
                                ),
                      ],
                    ),
                  ),
                  if (hud.isNewHighScore && !isPaused) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: HypergridTheme.gold.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: HypergridTheme.gold),
                      ),
                      child: const Text(
                        '¡NUEVO RÉCORD LOCAL!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'serif',
                          color: HypergridTheme.goldBright,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (isPaused) ...[
                    _OverlayButton(
                      label: 'REANUDAR',
                      color: HypergridTheme.gold,
                      filled: true,
                      onPressed: widget.onResume,
                    ),
                    const SizedBox(height: 10),
                    _OverlayButton(
                      label: 'AJUSTES',
                      color: HypergridTheme.gold,
                      filled: false,
                      onPressed: () => setState(() => _showingSettings = true),
                    ),
                  ],
                  if (hud.playState == GamePlayState.stageClear &&
                      !isSpellPractice)
                    _OverlayButton(
                      label: isArcade
                          ? 'CONTINUAR AL ACTO ${hud.stageNumber + 1}/6'
                          : 'SIGUIENTE ESCENARIO (${hud.stageNumber + 1}/6)',
                      color: HypergridTheme.emerald,
                      filled: true,
                      onPressed: widget.onNextStage,
                    ),
                  if (hud.playState != GamePlayState.stageClear ||
                      isSpellPractice) ...[
                    if (isPaused) const SizedBox(height: 10),
                    _OverlayButton(
                      label: isSpellPractice
                          ? (isPaused
                              ? 'REINICIAR SPELL CARD'
                              : 'REINTENTAR SPELL CARD')
                          : (isArcade
                              ? (hud.playState == GamePlayState.finalVictory
                                  ? 'NUEVA CORRIDA ARCADE'
                                  : (isPaused
                                      ? 'REINICIAR ARCADE'
                                      : 'REINTENTAR ARCADE (ACTO I)'))
                              : 'REINTENTAR ESCENARIO'),
                      color: isSpellPractice &&
                              hud.playState == GamePlayState.stageClear
                          ? HypergridTheme.goldBright
                          : HypergridTheme.crimsonGlow,
                      filled: hud.playState == GamePlayState.gameOver ||
                          (isSpellPractice &&
                              hud.playState == GamePlayState.stageClear),
                      onPressed: widget.onRestart,
                    ),
                  ],
                  const SizedBox(height: 10),
                  _OverlayButton(
                    label: isSpellPractice
                        ? 'VOLVER A ESCENARIOS'
                        : 'VOLVER AL MENÚ',
                    color: HypergridTheme.textMuted,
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
                        fontSize: 10.5,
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
                  fontFamily: 'serif',
                  color: HypergridTheme.parchment,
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
                fontSize: 12.5,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: const TextStyle(
              color: HypergridTheme.parchment,
              fontSize: 13,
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
                foregroundColor: const Color(0xFF140714),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: const BorderSide(
                    color: HypergridTheme.goldBright,
                    width: 1.0,
                  ),
                ),
              ),
              onPressed: onPressed,
              child: Text(
                label,
                style: const TextStyle(
                  fontFamily: 'serif',
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.0,
                ),
              ),
            )
          : OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: color,
                side: BorderSide(color: color.withValues(alpha: 0.85)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: onPressed,
              child: Text(
                label,
                style: const TextStyle(
                  fontFamily: 'serif',
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                ),
              ),
            ),
    );
  }
}
