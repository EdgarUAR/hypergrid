import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../domain/content/stages_catalog.dart';
import '../../domain/models/difficulty.dart';
import '../../services/storage_service.dart';

/// Pantalla de puntajes máximos locales por escenario y dificultad (RF-19, RN-09).
class HighScoresScreen extends StatefulWidget {
  const HighScoresScreen({super.key, required this.storageService});

  final StorageService storageService;

  @override
  State<HighScoresScreen> createState() => _HighScoresScreenState();
}

class _HighScoresScreenState extends State<HighScoresScreen> {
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
      appBar: AppBar(title: const Text('PUNTAJES MÁXIMOS')),
      body: SafeArea(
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
                    Difficulty.normal => HypergridTheme.cyan,
                    Difficulty.hard => HypergridTheme.magenta,
                  };
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: d == Difficulty.hard ? 0 : 8),
                      child: GestureDetector(
                        onTap: () => setState(() => _difficulty = d),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: selected
                                ? accent.withValues(alpha: 0.2)
                                : HypergridTheme.surface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: selected ? accent : Colors.white12,
                              width: selected ? 1.8 : 1.0,
                            ),
                          ),
                          child: Text(
                            d.label.toUpperCase(),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: selected
                                  ? Colors.white
                                  : HypergridTheme.textMuted,
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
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
                  border: Border.all(color: Colors.white12),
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
                            color: HypergridTheme.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '$totalScore pts',
                          style: const TextStyle(
                            color: HypergridTheme.amber,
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
                              : Colors.white10,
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
                                  '0${stage.stageNumber} · ${stage.title}',
                                  style: const TextStyle(
                                    color: Colors.white,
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
                            best > 0 ? '$best' : '—',
                            style: const TextStyle(
                              color: Colors.white,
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
    );
  }
}
