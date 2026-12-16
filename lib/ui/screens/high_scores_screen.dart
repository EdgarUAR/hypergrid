import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../domain/content/stages_catalog.dart';
import '../../domain/models/difficulty.dart';
import '../../domain/models/game_mode.dart';
import '../../domain/models/playable_character.dart';
import '../../domain/models/save_data.dart';
import '../../services/storage_service.dart';
import '../formatters/score_formatter.dart';

/// Pantalla de puntajes máximos locales por santuario/dificultad y Top 5 Arcade (RF-19, RN-09, MNT-06, MNT-13).
class HighScoresScreen extends StatefulWidget {
  const HighScoresScreen({super.key, required this.storageService});

  final StorageService storageService;

  @override
  State<HighScoresScreen> createState() => _HighScoresScreenState();
}

class _HighScoresScreenState extends State<HighScoresScreen> {
  static const List<String> _romanAct = ['I', 'II', 'III', 'IV', 'V', 'VI'];

  GameMode _mode = GameMode.campaign;
  Difficulty _difficulty = Difficulty.normal;

  @override
  Widget build(BuildContext context) {
    final save = widget.storageService.data;
    final defeated = save.defeatedBosses[_difficulty] ?? const <int>{};
    int totalScore = 0;
    for (final stage in StagesCatalog.stages) {
      totalScore += save.highScoreFor(stage.stageNumber, _difficulty);
    }
    final arcadeTop = save.arcadeTopFor(_difficulty);
    final bestArcade = save.bestArcadeScoreFor(_difficulty);
    final hasArcadeClear = save.hasArcadeClear(_difficulty);

    return Scaffold(
      appBar: AppBar(
        title: const Text('PUNTAJES MÁXIMOS'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: HypergridTheme.gold.withValues(alpha: 0.35),
          ),
        ),
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF140714), HypergridTheme.bg],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Pestañas CAMPAÑA | ARCADE (MNT-13)
                Row(
                  children: GameMode.values.map((m) {
                    final selected = m == _mode;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: m == GameMode.campaign ? 6 : 0,
                          left: m == GameMode.arcade ? 6 : 0,
                        ),
                        child: GestureDetector(
                          onTap: () => setState(() => _mode = m),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: selected
                                  ? HypergridTheme.crimson.withValues(alpha: 0.32)
                                  : HypergridTheme.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: selected
                                    ? HypergridTheme.goldBright
                                    : HypergridTheme.gold.withValues(alpha: 0.22),
                                width: selected ? 1.8 : 1.0,
                              ),
                            ),
                            child: Text(
                              m.label.toUpperCase(),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'serif',
                                color: selected
                                    ? HypergridTheme.parchment
                                    : HypergridTheme.textMuted,
                                fontWeight: FontWeight.w900,
                                fontSize: 12,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: Difficulty.values.map((d) {
                    final selected = d == _difficulty;
                    final accent = switch (d) {
                      Difficulty.easy => HypergridTheme.emerald,
                      Difficulty.normal => HypergridTheme.gold,
                      Difficulty.hard => HypergridTheme.crimsonGlow,
                      Difficulty.lunatic => HypergridTheme.lunarViolet,
                    };
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: d == Difficulty.values.last ? 0 : 6,
                        ),
                        child: GestureDetector(
                          onTap: () => setState(() => _difficulty = d),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: 10,
                              horizontal: 2,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? accent.withValues(alpha: 0.22)
                                  : HypergridTheme.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: selected
                                    ? accent
                                    : HypergridTheme.gold
                                        .withValues(alpha: 0.20),
                                width: selected ? 1.8 : 1.0,
                              ),
                            ),
                            child: Text(
                              d.label.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'serif',
                                color: selected
                                    ? HypergridTheme.parchment
                                    : HypergridTheme.textMuted,
                                fontWeight: FontWeight.w900,
                                fontSize: 10.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: HypergridTheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: HypergridTheme.gold.withValues(alpha: 0.40),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: _mode.isArcade
                        ? [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'MEJOR RÉCORD ARCADE',
                                  style: TextStyle(
                                    fontFamily: 'serif',
                                    color: HypergridTheme.textMuted,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${formatScore(bestArcade)} pts',
                                  style: const TextStyle(
                                    color: HypergridTheme.goldBright,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const Text(
                                  'MEDALLA 1CC',
                                  style: TextStyle(
                                    fontFamily: 'serif',
                                    color: HypergridTheme.textMuted,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  hasArcadeClear ? 'LOGRADA' : 'PENDIENTE',
                                  style: TextStyle(
                                    color: hasArcadeClear
                                        ? HypergridTheme.emerald
                                        : HypergridTheme.textMuted,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ]
                        : [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'SUMA DE RÉCORDS',
                                  style: TextStyle(
                                    fontFamily: 'serif',
                                    color: HypergridTheme.textMuted,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${formatScore(totalScore)} pts',
                                  style: const TextStyle(
                                    color: HypergridTheme.goldBright,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                const Text(
                                  'JEFES DERROTADOS',
                                  style: TextStyle(
                                    fontFamily: 'serif',
                                    color: HypergridTheme.textMuted,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${defeated.length} / 6',
                                  style: const TextStyle(
                                    color: HypergridTheme.emerald,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ],
                  ),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: _mode.isArcade
                      ? _buildArcadeTopList(arcadeTop)
                      : ListView.separated(
                    itemCount: StagesCatalog.stages.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final stage = StagesCatalog.stages[index];
                      final best =
                          save.highScoreFor(stage.stageNumber, _difficulty);
                      final isDefeated = defeated.contains(stage.stageNumber);
                      final accent = Color(stage.themeColorArgb);
                      final roman = _romanAct[stage.stageNumber - 1];

                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: HypergridTheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDefeated
                                ? accent.withValues(alpha: 0.55)
                                : HypergridTheme.gold.withValues(alpha: 0.16),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isDefeated
                                  ? Icons.verified_rounded
                                  : Icons.radio_button_unchecked,
                              color: isDefeated ? accent : Colors.white24,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Acto $roman · ${stage.title}',
                                    style: const TextStyle(
                                      fontFamily: 'serif',
                                      color: HypergridTheme.parchment,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    stage.boss.name,
                                    style: TextStyle(
                                      color: accent,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              best > 0 ? formatScore(best) : '—',
                              style: const TextStyle(
                                color: HypergridTheme.goldBright,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildArcadeTopList(List<ArcadeScoreEntry> entries) {
    if (entries.isEmpty) {
      return Center(
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: HypergridTheme.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: HypergridTheme.gold.withValues(alpha: 0.25),
            ),
          ),
          child: Text(
            'Aún no hay corridas Arcade en ${_difficulty.label}.\nElige ARCADE en el menú principal para registrar tu Top 5.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: HypergridTheme.textMuted,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ),
      );
    }

    return ListView.separated(
      itemCount: entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final entry = entries[index];
        final rankColor = switch (index) {
          0 => HypergridTheme.goldBright,
          1 => HypergridTheme.parchment,
          2 => HypergridTheme.amber,
          _ => HypergridTheme.textMuted,
        };
        final roman = _romanAct[(entry.stageReached - 1).clamp(0, 5)];
        final charName = PlayableCharacter.byId(entry.characterId).name;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: HypergridTheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: entry.cleared
                  ? HypergridTheme.emerald.withValues(alpha: 0.55)
                  : HypergridTheme.gold.withValues(alpha: 0.20),
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 30,
                child: Text(
                  '#${index + 1}',
                  style: TextStyle(
                    fontFamily: 'serif',
                    color: rankColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.cleared ? '6 actos · 1CC' : 'Alcanzó Acto $roman',
                      style: TextStyle(
                        fontFamily: 'serif',
                        color: entry.cleared
                            ? HypergridTheme.emerald
                            : HypergridTheme.parchment,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      '$charName · SC ${entry.spellCardsCaptured}/18',
                      style: const TextStyle(
                        color: HypergridTheme.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                formatScore(entry.score),
                style: const TextStyle(
                  color: HypergridTheme.goldBright,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
