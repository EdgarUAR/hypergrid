import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../game/hud_snapshot.dart';

/// Overlays modales de Pausa, Victoria de escenario, Victoria final y Game Over (RF-04, RF-17).
class GameModalOverlay extends StatelessWidget {
  const GameModalOverlay({
    super.key,
    required this.hud,
    required this.onResume,
    required this.onRestart,
    required this.onNextStage,
    required this.onExitToMenu,
  });

  final HudSnapshot hud;
  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onNextStage;
  final VoidCallback onExitToMenu;

  @override
  Widget build(BuildContext context) {
    if (hud.playState == GamePlayState.playing) {
      return const SizedBox.shrink();
    }

    final (title, subtitle, accent) = switch (hud.playState) {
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
      padding: const EdgeInsets.all(24),
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Container(
          padding: const EdgeInsets.all(22),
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
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: HypergridTheme.textMuted,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 18),
              _StatRow('Dificultad', hud.difficulty.label),
              _StatRow('Puntaje', '${hud.score}'),
              _StatRow('Graze', '${hud.graze}'),
              _StatRow('Spell Cards capturadas', '${hud.spellCardsCaptured}/3'),
              if (hud.isNewHighScore && hud.playState != GamePlayState.paused) ...[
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
              const SizedBox(height: 20),
              if (hud.playState == GamePlayState.paused)
                _OverlayButton(
                  label: 'REANUDAR',
                  color: HypergridTheme.cyan,
                  filled: true,
                  onPressed: onResume,
                ),
              if (hud.playState == GamePlayState.stageClear)
                _OverlayButton(
                  label: 'SIGUIENTE ESCENARIO (${hud.stageNumber + 1}/6)',
                  color: HypergridTheme.emerald,
                  filled: true,
                  onPressed: onNextStage,
                ),
              if (hud.playState != GamePlayState.stageClear) ...[
                if (hud.playState == GamePlayState.paused)
                  const SizedBox(height: 10),
                _OverlayButton(
                  label: 'REINTENTAR ESCENARIO',
                  color: HypergridTheme.amber,
                  filled: hud.playState == GamePlayState.gameOver,
                  onPressed: onRestart,
                ),
              ],
              const SizedBox(height: 10),
              _OverlayButton(
                label: 'VOLVER AL MENÚ',
                color: Colors.white54,
                filled: false,
                onPressed: onExitToMenu,
              ),
            ],
          ),
        ),
      ),
      ),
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
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: HypergridTheme.textMuted, fontSize: 13),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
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
      height: 46,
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
