import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../domain/content/stages_catalog.dart';
import '../../domain/models/difficulty.dart';
import '../../domain/models/game_mode.dart';
import '../../domain/models/playable_character.dart';
import '../../domain/models/save_data.dart';
import '../../services/storage_service.dart';
import '../formatters/score_formatter.dart';
import '../widgets/shrine_chrome.dart';

/// Pantalla de puntajes máximos locales por santuario/dificultad y Top 5 Arcade (RF-19, RN-09, MNT-06, MNT-13, MNT-18).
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

    return ShrineSubmenuScaffold(
      title: 'PUNTAJES MÁXIMOS',
      subtitle: _mode.isArcade
          ? 'Salón de Honor · Modo Arcade (${_difficulty.label})'
          : 'Registros del Santuario · Campaña (${_difficulty.label})',
      accentColor: _mode.isArcade ? HypergridTheme.crimsonGlow : HypergridTheme.gold,
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Pestañas CAMPAÑA | ARCADE (MNT-13, MNT-18)
            Row(
              children: GameMode.values.map((m) {
                final selected = m == _mode;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: m == GameMode.campaign ? 6 : 0,
                      left: m == GameMode.arcade ? 6 : 0,
                    ),
                    child: ShrineSegmentedTab(
                      label: m.label.toUpperCase(),
                      selected: selected,
                      accent: m == GameMode.arcade
                          ? HypergridTheme.crimsonGlow
                          : HypergridTheme.gold,
                      onTap: () => setState(() => _mode = m),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            ShrineDifficultyBar(
              selected: _difficulty,
              onSelected: (d) => setState(() => _difficulty = d),
            ),
            const SizedBox(height: 12),
            ShrinePanel(
              accent: _mode.isArcade
                  ? HypergridTheme.crimsonGlow
                  : HypergridTheme.gold,
              highlighted: true,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${formatScore(bestArcade)} pts',
                              style: const TextStyle(
                                color: HypergridTheme.goldBright,
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                fontFeatures: [FontFeature.tabularFigures()],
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
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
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
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${formatScore(totalScore)} pts',
                              style: const TextStyle(
                                color: HypergridTheme.goldBright,
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                fontFeatures: [FontFeature.tabularFigures()],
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
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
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
            const SizedBox(height: 12),
            Expanded(
              child: _mode.isArcade
                  ? _buildArcadeTopList(arcadeTop)
                  : ListView.separated(
                      padding: const EdgeInsets.only(bottom: 8),
                      itemCount: StagesCatalog.stages.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 9),
                      itemBuilder: (context, index) {
                        final stage = StagesCatalog.stages[index];
                        final best =
                            save.highScoreFor(stage.stageNumber, _difficulty);
                        final isDefeated =
                            defeated.contains(stage.stageNumber);
                        final accent = Color(stage.themeColorArgb);
                        final roman = _romanAct[stage.stageNumber - 1];

                        return ShrinePanel(
                          accent: accent,
                          highlighted: isDefeated,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 11,
                          ),
                          child: Row(
                            children: [
                              ShrinePortraitMedallion(
                                assetPath:
                                    'assets/images/sprites/boss_${stage.stageNumber}.png',
                                accent: accent,
                                size: 46,
                                fallbackText: roman,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            'Acto $roman · ${stage.title}',
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontFamily: 'serif',
                                              color: HypergridTheme.parchment,
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13.5,
                                            ),
                                          ),
                                        ),
                                        if (isDefeated) ...[
                                          const SizedBox(width: 6),
                                          Icon(
                                            Icons.verified_rounded,
                                            color: accent,
                                            size: 16,
                                          ),
                                        ],
                                      ],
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
                              const SizedBox(width: 8),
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
    );
  }

  Widget _buildArcadeTopList(List<ArcadeScoreEntry> entries) {
    if (entries.isEmpty) {
      return Center(
        child: ShrinePanel(
          accent: HypergridTheme.gold,
          padding: const EdgeInsets.all(20),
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
      padding: const EdgeInsets.only(bottom: 8),
      itemCount: entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 9),
      itemBuilder: (context, index) {
        final entry = entries[index];
        final rankColor = switch (index) {
          0 => HypergridTheme.goldBright,
          1 => HypergridTheme.parchment,
          2 => HypergridTheme.amber,
          _ => HypergridTheme.textMuted,
        };
        final roman = _romanAct[(entry.stageReached - 1).clamp(0, 5)];
        final character = PlayableCharacter.byId(entry.characterId);
        final charColor = Color(character.primaryColorArgb);

        return ShrinePanel(
          accent: entry.cleared ? HypergridTheme.emerald : charColor,
          highlighted: index == 0 || entry.cleared,
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          child: Row(
            children: [
              SizedBox(
                width: 30,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (index == 0)
                      const Icon(
                        Icons.workspace_premium_rounded,
                        color: HypergridTheme.goldBright,
                        size: 16,
                      ),
                    Text(
                      '#${index + 1}',
                      style: TextStyle(
                        fontFamily: 'serif',
                        color: rankColor,
                        fontSize: index == 0 ? 14 : 15.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              ShrinePortraitMedallion(
                assetPath: character.spriteAsset,
                accent: charColor,
                size: 44,
              ),
              const SizedBox(width: 10),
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
                        fontSize: 13.5,
                      ),
                    ),
                    Text(
                      '${character.name} · SC ${entry.spellCardsCaptured}/18',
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
