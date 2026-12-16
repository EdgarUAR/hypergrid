import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../domain/models/difficulty.dart';
import '../../domain/models/game_mode.dart';
import '../../domain/models/playable_character.dart';
import '../../services/audio_service.dart';
import '../../services/storage_service.dart';
import '../formatters/score_formatter.dart';
import 'character_select_screen.dart';
import 'how_to_play_screen.dart';

/// Pantalla dedicada de selección de dificultad tras pulsar INICIAR o ARCADE (MNT-09, MNT-13).
class DifficultySelectScreen extends StatelessWidget {
  const DifficultySelectScreen({
    super.key,
    this.mode = GameMode.campaign,
    required this.initialDifficulty,
    required this.storageService,
    required this.audioService,
    required this.onDifficultySelected,
  });

  final GameMode mode;
  final Difficulty initialDifficulty;
  final StorageService storageService;
  final AudioService audioService;
  final ValueChanged<Difficulty> onDifficultySelected;

  @override
  Widget build(BuildContext context) {
    final save = storageService.data;
    final isArcade = mode.isArcade;

    return Scaffold(
      backgroundColor: HypergridTheme.bg,
      appBar: AppBar(
        title: Text(isArcade ? 'ARCADE · DIFICULTAD' : 'ELIGE TU DIFICULTAD'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: HypergridTheme.gold.withValues(alpha: 0.38),
          ),
        ),
      ),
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
                  colors: [Color(0xFF1F0916), HypergridTheme.bg],
                ),
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(color: Color(0xB809040C)),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 18,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            isArcade
                                ? 'Corrida completa Actos I → VI · Sin créditos · 1UP por puntaje y acto limpio'
                                : 'Campaña completa desde el Acto I · 6 Santuarios',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'serif',
                              color: HypergridTheme.goldBright,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              shadows: [
                                Shadow(color: Colors.black, blurRadius: 6),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          for (final d in Difficulty.values) ...[
                            _DifficultyCard(
                              mode: mode,
                              difficulty: d,
                              recommended: d == initialDifficulty,
                              defeatedCount:
                                  save.defeatedBosses[d]?.length ?? 0,
                              bestArcadeScore: save.bestArcadeScoreFor(d),
                              hasArcadeClear: save.hasArcadeClear(d),
                              onTap: () {
                                onDifficultySelected(d);
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute<void>(
                                    builder: (_) => CharacterSelectScreen(
                                      stageNumber: 1,
                                      difficulty: d,
                                      mode: mode,
                                      initialCharacter: PlayableCharacter.byId(
                                        save.lastCharacterId,
                                      ),
                                      onCharacterSelected: (c) => storageService
                                          .updateLastCharacter(c.id),
                                      storageService: storageService,
                                      audioService: audioService,
                                    ),
                                  ),
                                );
                              },
                            ),
                            if (d != Difficulty.values.last)
                              const SizedBox(height: 12),
                          ],
                          const SizedBox(height: 14),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: HypergridTheme.goldBright,
                              side: BorderSide(
                                color: HypergridTheme.gold.withValues(
                                  alpha: 0.72,
                                ),
                              ),
                              backgroundColor:
                                  HypergridTheme.surface.withValues(alpha: 0.85),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const HowToPlayScreen(),
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.help_outline_rounded,
                              size: 20,
                            ),
                            label: const Text(
                              'CÓMO JUGAR',
                              style: TextStyle(
                                fontFamily: 'serif',
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.1,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            isArcade
                                ? 'Conservas vidas, bombas, Poder y puntaje entre los 6 actos (máx. 5 vidas).'
                                : '¿Quieres jugar un acto ya desbloqueado? Usa ESCENARIOS en el menú.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: HypergridTheme.textMuted
                                  .withValues(alpha: 0.90),
                              fontSize: 11,
                            ),
                          ),
                        ],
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

class _DifficultyCard extends StatelessWidget {
  const _DifficultyCard({
    required this.mode,
    required this.difficulty,
    required this.recommended,
    required this.defeatedCount,
    required this.bestArcadeScore,
    required this.hasArcadeClear,
    required this.onTap,
  });

  final GameMode mode;
  final Difficulty difficulty;
  final bool recommended;
  final int defeatedCount;
  final int bestArcadeScore;
  final bool hasArcadeClear;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (accent, subtitle, rankTag) = switch (difficulty) {
      Difficulty.easy => (
          HypergridTheme.emerald,
          'Ritual Sereno',
          'MODO INTRODUCTORIO',
        ),
      Difficulty.normal => (
          HypergridTheme.gold,
          'Danza del Santuario',
          'EXPERIENCIA CLÁSICA',
        ),
      Difficulty.hard => (
          HypergridTheme.crimsonGlow,
          'Luna Sangrienta',
          'RETO DANMAKU',
        ),
      Difficulty.lunatic => (
          HypergridTheme.lunarViolet,
          'Eclipse Absoluto',
          'MODO EXTREMO',
        ),
    };

    return Material(
      color: HypergridTheme.surface.withValues(alpha: 0.90),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        splashColor: accent.withValues(alpha: 0.25),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: recommended
                  ? accent
                  : accent.withValues(alpha: 0.55),
              width: recommended ? 2.0 : 1.3,
            ),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: recommended ? 0.24 : 0.10),
                blurRadius: 14,
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          difficulty.label.toUpperCase(),
                          style: TextStyle(
                            fontFamily: 'serif',
                            color: accent,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.8,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.55),
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            rankTag,
                            style: TextStyle(
                              color: accent,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$subtitle · ${difficulty.description}',
                      style: const TextStyle(
                        color: HypergridTheme.parchment,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      mode.isArcade
                          ? 'Capacidad: ${difficulty.enemyBulletPoolCapacity} balas · ${bestArcadeScore > 0 ? 'Récord: ${formatScore(bestArcadeScore)}${hasArcadeClear ? ' · 1CC' : ''}' : 'Sin récord Arcade'}'
                          : 'Capacidad: ${difficulty.enemyBulletPoolCapacity} balas · Jefes derrotados: $defeatedCount/6',
                      style: const TextStyle(
                        color: HypergridTheme.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(Icons.play_arrow_rounded, color: accent, size: 28),
            ],
          ),
        ),
      ),
    );
  }
}
