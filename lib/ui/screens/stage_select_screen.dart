import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../domain/content/stages_catalog.dart';
import '../../domain/models/difficulty.dart';
import '../../domain/models/playable_character.dart';
import '../../domain/models/save_data.dart';
import '../../domain/models/stage_models.dart';
import '../../services/audio_service.dart';
import '../../services/storage_service.dart';
import '../formatters/score_formatter.dart';
import '../widgets/shrine_chrome.dart';
import 'character_select_screen.dart';

/// Selector de los 6 santuarios y práctica de Spell Cards (RF-02, RF-03, P-01, MNT-06, MNT-17, MNT-18).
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
  int _selectedTab = 0; // 0 = ACTOS, 1 = SPELL CARDS

  @override
  void initState() {
    super.initState();
    _difficulty = widget.initialDifficulty;
  }

  List<_SpellCardEntry> _buildSpellCards() {
    final entries = <_SpellCardEntry>[];
    for (final stage in StagesCatalog.stages) {
      for (int i = 0; i < stage.boss.phases.length; i++) {
        final phase = stage.boss.phases[i];
        if (phase.isSpellCard) {
          entries.add(
            _SpellCardEntry(
              stage: stage,
              phaseIndex: i,
              phase: phase,
            ),
          );
        }
      }
    }
    return entries;
  }

  @override
  Widget build(BuildContext context) {
    final save = widget.storageService.data;

    return ShrineSubmenuScaffold(
      title: 'ESCENARIOS',
      subtitle: _selectedTab == 0
          ? 'Elige un Santuario desbloqueado'
          : '18 Spell Cards · Práctica directa de jefes',
      accentColor: _selectedTab == 0
          ? HypergridTheme.gold
          : HypergridTheme.crimsonGlow,
      body: Column(
        children: [
          // Pestañas ACTOS | SPELL CARDS (Opción B, MNT-17, MNT-18)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: ShrineSegmentedTab(
                    label: 'ACTOS',
                    selected: _selectedTab == 0,
                    accent: HypergridTheme.gold,
                    onTap: () => setState(() => _selectedTab = 0),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ShrineSegmentedTab(
                    label: 'SPELL CARDS',
                    selected: _selectedTab == 1,
                    accent: HypergridTheme.crimsonGlow,
                    onTap: () => setState(() => _selectedTab = 1),
                  ),
                ),
              ],
            ),
          ),

          // Barra de dificultad unificada
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: ShrineDifficultyBar(
              selected: _difficulty,
              showBulletCount: true,
              onSelected: (d) => setState(() => _difficulty = d),
            ),
          ),

          // Lista de 6 escenarios (Vista 1) o 18 Spell Cards
          Expanded(
            child: _selectedTab == 0
                ? _buildActsList(context, save)
                : _buildSpellCardsList(context, save),
          ),
        ],
      ),
    );
  }

  Widget _buildActsList(BuildContext context, SaveData save) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 22),
      itemCount: StagesCatalog.stages.length,
      separatorBuilder: (_, _) => const SizedBox(height: 11),
      itemBuilder: (context, index) {
        final stage = StagesCatalog.stages[index];
        final unlocked = save.isStageUnlocked(stage.stageNumber);
        final defeated = save.isBossDefeated(stage.stageNumber, _difficulty);
        final best = save.highScoreFor(stage.stageNumber, _difficulty);
        final color = Color(stage.themeColorArgb);
        final roman = _romanAct[stage.stageNumber - 1];

        return ShrinePanel(
          accent: color,
          highlighted: defeated,
          dimmed: !unlocked,
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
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
                        onCharacterSelected: (c) =>
                            widget.storageService.updateLastCharacter(c.id),
                        storageService: widget.storageService,
                        audioService: widget.audioService,
                      ),
                    ),
                  );
                  if (mounted) setState(() {});
                }
              : null,
          backgroundWidget: Stack(
            fit: StackFit.expand,
            children: [
              Opacity(
                opacity: unlocked ? 0.36 : 0.14,
                child: Image.asset(
                  'assets/images/stages/stage_${stage.stageNumber}_bg.jpg',
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: unlocked
                        ? [
                            const Color(0xEC160816),
                            const Color(0xBC180918),
                            color.withValues(alpha: 0.18),
                          ]
                        : const [
                            Color(0xE8100712),
                            Color(0xDA0E0610),
                          ],
                  ),
                ),
              ),
            ],
          ),
          child: Row(
            children: [
              ShrinePortraitMedallion(
                assetPath: 'assets/images/sprites/boss_${stage.stageNumber}.png',
                accent: color,
                size: 54,
                fallbackText: roman,
                locked: !unlocked,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: unlocked
                                ? color.withValues(alpha: 0.22)
                                : Colors.white10,
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(
                              color: unlocked
                                  ? color.withValues(alpha: 0.70)
                                  : Colors.white24,
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            'ACTO $roman',
                            style: TextStyle(
                              fontFamily: 'serif',
                              color: unlocked ? color : Colors.white38,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (defeated)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: HypergridTheme.emerald
                                  .withValues(alpha: 0.20),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: HypergridTheme.emerald),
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
                    const SizedBox(height: 4),
                    Text(
                      stage.title,
                      style: TextStyle(
                        fontFamily: 'serif',
                        color: unlocked
                            ? HypergridTheme.parchment
                            : Colors.white38,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Jefe: ${stage.boss.name} (${stage.boss.subtitle}) · 6 fases',
                      style: TextStyle(
                        color: unlocked
                            ? HypergridTheme.textMuted
                            : Colors.white24,
                        fontSize: 11.5,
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
              if (unlocked) ...[
                const SizedBox(width: 6),
                Icon(Icons.chevron_right_rounded, color: color, size: 24),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildSpellCardsList(BuildContext context, SaveData save) {
    final entries = _buildSpellCards();
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 22),
      itemCount: entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final entry = entries[index];
        final stage = entry.stage;
        final phase = entry.phase;
        final unlocked = save.isStageUnlocked(stage.stageNumber);
        final color = Color(stage.themeColorArgb);
        final roman = _romanAct[stage.stageNumber - 1];

        return ShrinePanel(
          accent: color,
          dimmed: !unlocked,
          padding: const EdgeInsets.all(12),
          onTap: unlocked
              ? () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CharacterSelectScreen(
                        stageNumber: stage.stageNumber,
                        difficulty: _difficulty,
                        practiceSpellPhaseIndex: entry.phaseIndex,
                        initialCharacter: PlayableCharacter.byId(
                          save.lastCharacterId,
                        ),
                        onCharacterSelected: (c) =>
                            widget.storageService.updateLastCharacter(c.id),
                        storageService: widget.storageService,
                        audioService: widget.audioService,
                      ),
                    ),
                  );
                  if (mounted) setState(() {});
                }
              : null,
          backgroundWidget: unlocked
              ? DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        Colors.transparent,
                        color.withValues(alpha: 0.12),
                      ],
                    ),
                  ),
                )
              : null,
          child: Row(
            children: [
              ShrinePortraitMedallion(
                assetPath: 'assets/images/sprites/boss_${stage.stageNumber}.png',
                accent: color,
                size: 50,
                fallbackText: roman,
                locked: !unlocked,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'ACTO $roman · ${stage.boss.name} · FASE ${phase.phaseNumber}',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: unlocked ? color : Colors.white38,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: unlocked
                                ? HypergridTheme.gold.withValues(alpha: 0.14)
                                : Colors.white10,
                            borderRadius: BorderRadius.circular(5),
                            border: Border.all(
                              color: unlocked
                                  ? HypergridTheme.gold.withValues(alpha: 0.45)
                                  : Colors.white24,
                              width: 0.7,
                            ),
                          ),
                          child: Text(
                            '${phase.durationSec.toInt()} s',
                            style: TextStyle(
                              color: unlocked
                                  ? HypergridTheme.goldBright
                                  : Colors.white24,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      phase.title,
                      style: TextStyle(
                        fontFamily: 'serif',
                        color: unlocked
                            ? HypergridTheme.parchment
                            : Colors.white38,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      unlocked
                          ? 'Practicar · 1 vida, 0 bombas, Poder 3.00'
                          : 'Desbloquea el Acto $roman en Campaña',
                      style: TextStyle(
                        color: unlocked
                            ? HypergridTheme.textMuted
                            : Colors.white24,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              if (unlocked) ...[
                const SizedBox(width: 6),
                Icon(Icons.play_arrow_rounded, color: color, size: 24),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _SpellCardEntry {
  const _SpellCardEntry({
    required this.stage,
    required this.phaseIndex,
    required this.phase,
  });

  final StageDef stage;
  final int phaseIndex;
  final BossPhaseDef phase;
}
