import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../domain/content/stages_catalog.dart';
import '../../domain/models/difficulty.dart';
import '../../domain/models/playable_character.dart';
import '../../services/audio_service.dart';
import '../../services/storage_service.dart';
import '../formatters/score_formatter.dart';
import 'character_select_screen.dart';

/// Selector de los 6 santuarios con estado de desbloqueo y dificultad (RF-02, RF-03, P-01, MNT-06).
class StageSelectScreen extends StatefulWidget {
  const StageSelectScreen({
    super.key,
    required this.initialDifficulty,
    required this.storageService,
    required this.audioService,
  });

  final Difficulty initialDifficulty;
  final StorageService storageService;
  final AudioService audioService;

  @override
  State<StageSelectScreen> createState() => _StageSelectScreenState();
}

class _StageSelectScreenState extends State<StageSelectScreen> {
  static const List<String> _romanAct = ['I', 'II', 'III', 'IV', 'V', 'VI'];

  late Difficulty _difficulty;

  @override
  void initState() {
    super.initState();
    _difficulty = widget.initialDifficulty;
  }

  @override
  Widget build(BuildContext context) {
    final save = widget.storageService.data;

    return Scaffold(
      appBar: AppBar(
        title: const Text('ESCENARIOS'),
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
          child: Column(
            children: [
              // Barra de dificultad
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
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
                              vertical: 9,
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
                            child: Column(
                              children: [
                                Text(
                                  d.label.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'serif',
                                    color: selected
                                        ? HypergridTheme.parchment
                                        : HypergridTheme.textMuted,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  '${d.enemyBulletPoolCapacity} balas',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: selected
                                        ? accent
                                        : HypergridTheme.textMuted,
                                    fontSize: 9.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

              // Lista de 6 escenarios místicos
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  itemCount: StagesCatalog.stages.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final stage = StagesCatalog.stages[index];
                    final unlocked = save.isStageUnlocked(stage.stageNumber);
                    final defeated =
                        save.isBossDefeated(stage.stageNumber, _difficulty);
                    final best =
                        save.highScoreFor(stage.stageNumber, _difficulty);
                    final color = Color(stage.themeColorArgb);
                    final roman = _romanAct[stage.stageNumber - 1];

                    return Material(
                      color: unlocked
                          ? HypergridTheme.surface
                          : HypergridTheme.surface.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: unlocked
                            ? () async {
                                await Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => CharacterSelectScreen(
                                      stageNumber: stage.stageNumber,
                                      difficulty: _difficulty,
                                      initialCharacter: PlayableCharacter.byId(
                                        save.lastCharacterId,
                                      ),
                                      onCharacterSelected: (c) => widget
                                          .storageService
                                          .updateLastCharacter(c.id),
                                      storageService: widget.storageService,
                                      audioService: widget.audioService,
                                    ),
                                  ),
                                );
                                if (mounted) setState(() {});
                              }
                            : null,
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: unlocked
                                  ? color.withValues(alpha: 0.65)
                                  : HypergridTheme.gold
                                      .withValues(alpha: 0.14),
                              width: 1.4,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: unlocked
                                      ? color.withValues(alpha: 0.16)
                                      : Colors.white10,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: unlocked
                                        ? HypergridTheme.gold
                                            .withValues(alpha: 0.75)
                                        : Colors.white24,
                                  ),
                                ),
                                child: unlocked
                                    ? Text(
                                        roman,
                                        style: TextStyle(
                                          fontFamily: 'serif',
                                          color: color,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.lock_outline,
                                        color: Colors.white38,
                                        size: 20,
                                      ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            stage.title,
                                            style: TextStyle(
                                              fontFamily: 'serif',
                                              color: unlocked
                                                  ? HypergridTheme.parchment
                                                  : Colors.white38,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        if (defeated)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: HypergridTheme.emerald
                                                  .withValues(alpha: 0.18),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                              border: Border.all(
                                                color: HypergridTheme.emerald,
                                              ),
                                            ),
                                            child: const Text(
                                              'SUPERADO',
                                              style: TextStyle(
                                                color: HypergridTheme.emerald,
                                                fontSize: 9,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'Jefe: ${stage.boss.name} (${stage.boss.subtitle}) · 6 fases',
                                      style: TextStyle(
                                        color: unlocked
                                            ? HypergridTheme.textMuted
                                            : Colors.white24,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      unlocked
                                          ? 'Récord (${_difficulty.label}): ${formatScore(best)} pts'
                                          : 'Derrota al jefe anterior para desbloquear',
                                      style: TextStyle(
                                        color: unlocked
                                            ? HypergridTheme.goldBright
                                            : Colors.white24,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (unlocked)
                                Icon(Icons.chevron_right, color: color),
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
        ),
      ),
    );
  }
}
