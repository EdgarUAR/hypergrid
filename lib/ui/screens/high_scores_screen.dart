import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../domain/content/stages_catalog.dart';
import '../../domain/models/difficulty.dart';
import '../../services/storage_service.dart';
import '../formatters/score_formatter.dart';

/// Pantalla de puntajes máximos locales por santuario y dificultad (RF-19, RN-09, MNT-06).
class HighScoresScreen extends StatefulWidget {
  const HighScoresScreen({super.key, required this.storageService});

  final StorageService storageService;

  @override
  State<HighScoresScreen> createState() => _HighScoresScreenState();
}

class _HighScoresScreenState extends State<HighScoresScreen> {
  static const List<String> _romanAct = ['I', 'II', 'III', 'IV', 'V', 'VI'];

  Difficulty _difficulty = Difficulty.normal;

  @override
  Widget build(BuildContext context) {
    final save = widget.storageService.data;
    final defeated = save.defeatedBosses[_difficulty] ?? const <int>{};
    int totalScore = 0;
    for (final stage in StagesCatalog.stages) {
      totalScore += save.highScoreFor(stage.stageNumber, _difficulty);
    }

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
                    children: [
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
                  child: ListView.separated(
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
}
