import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../domain/models/difficulty.dart';
import '../../domain/models/game_mode.dart';
import '../../domain/models/playable_character.dart';
import '../../services/audio_service.dart';
import '../../services/storage_service.dart';
import '../formatters/score_formatter.dart';
import '../widgets/shrine_chrome.dart';
import 'character_select_screen.dart';
import 'how_to_play_screen.dart';

/// Pantalla dedicada de selección de dificultad tras pulsar INICIAR o ARCADE (MNT-09, MNT-13, MNT-18).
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

    return ShrineSubmenuScaffold(
      title: isArcade ? 'ARCADE · DIFICULTAD' : 'ELIGE TU DIFICULTAD',
      subtitle: isArcade
          ? 'Corrida continua Actos I → VI · Sin créditos'
          : 'Campaña completa desde el Acto I · 6 Santuarios',
      accentColor: isArcade ? HypergridTheme.crimsonGlow : HypergridTheme.gold,
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ShrinePanel(
                      accent: isArcade
                          ? HypergridTheme.crimsonGlow
                          : HypergridTheme.gold,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isArcade
                                ? Icons.local_fire_department_rounded
                                : Icons.temple_buddhist_rounded,
                            color: isArcade
                                ? HypergridTheme.crimsonGlow
                                : HypergridTheme.goldBright,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              isArcade
                                  ? 'Modo Arcade 1CC · Vidas extra por puntaje (150k/400k/800k) y acto limpio'
                                  : 'Atraviesa las oleadas y purifica a cada guardiana en 6 fases',
                              style: const TextStyle(
                                color: HypergridTheme.parchment,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (final d in Difficulty.values) ...[
                      _DifficultyCard(
                        mode: mode,
                        difficulty: d,
                        recommended: d == initialDifficulty,
                        defeatedCount: save.defeatedBosses[d]?.length ?? 0,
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
                                onCharacterSelected: (c) =>
                                    storageService.updateLastCharacter(c.id),
                                storageService: storageService,
                                audioService: audioService,
                              ),
                            ),
                          );
                        },
                      ),
                      if (d != Difficulty.values.last)
                        const SizedBox(height: 11),
                    ],
                    const SizedBox(height: 16),
                    ShrinePanel(
                      accent: HypergridTheme.gold,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const HowToPlayScreen(),
                          ),
                        );
                      },
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.help_outline_rounded,
                            color: HypergridTheme.goldBright,
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'CÓMO JUGAR',
                            style: TextStyle(
                              fontFamily: 'serif',
                              color: HypergridTheme.goldBright,
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      isArcade
                          ? 'Conservas vidas, bombas, Poder y puntaje entre los 6 actos (máx. 5 vidas).'
                          : '¿Quieres jugar un acto ya desbloqueado o practicar Spell Cards? Usa ESCENARIOS.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: HypergridTheme.textMuted.withValues(alpha: 0.90),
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
    final (accent, subtitle, rankTag, sealChar) = switch (difficulty) {
      Difficulty.easy => (
          HypergridTheme.emerald,
          'Ritual Sereno',
          'MODO INTRODUCTORIO',
          '易',
        ),
      Difficulty.normal => (
          HypergridTheme.gold,
          'Danza del Santuario',
          'EXPERIENCIA CLÁSICA',
          '常',
        ),
      Difficulty.hard => (
          HypergridTheme.crimsonGlow,
          'Luna Sangrienta',
          'RETO DANMAKU',
          '難',
        ),
      Difficulty.lunatic => (
          HypergridTheme.lunarViolet,
          'Eclipse Absoluto',
          'MODO EXTREMO',
          '狂',
        ),
    };

    return ShrinePanel(
      accent: accent,
      highlighted: recommended,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      onTap: onTap,
      backgroundWidget: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              accent.withValues(alpha: 0.14),
              Colors.transparent,
            ],
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  accent.withValues(alpha: 0.28),
                  const Color(0xE8130714),
                ],
              ),
              border: Border.all(
                color: accent.withValues(alpha: 0.85),
                width: 1.4,
              ),
            ),
            child: Text(
              sealChar,
              style: TextStyle(
                fontFamily: 'serif',
                color: accent,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 12),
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
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Container(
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
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: accent,
                            fontSize: 8.8,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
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
                    fontSize: 12,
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
          const SizedBox(width: 8),
          Icon(Icons.play_arrow_rounded, color: accent, size: 26),
        ],
      ),
    );
  }
}
