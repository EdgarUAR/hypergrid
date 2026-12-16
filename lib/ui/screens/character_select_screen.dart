import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../domain/content/stages_catalog.dart';
import '../../domain/models/difficulty.dart';
import '../../domain/models/game_mode.dart';
import '../../domain/models/playable_character.dart';
import '../../services/audio_service.dart';
import '../../services/storage_service.dart';
import '../widgets/shrine_chrome.dart';
import 'game_screen.dart';

/// Selector de los 6 personajes jugables tras elegir dificultad o escenario (MNT-15, MNT-18).
class CharacterSelectScreen extends StatelessWidget {
  const CharacterSelectScreen({
    super.key,
    required this.stageNumber,
    required this.difficulty,
    this.mode = GameMode.campaign,
    this.practiceSpellPhaseIndex,
    required this.storageService,
    required this.audioService,
    this.initialCharacter = PlayableCharacter.rei,
    this.onCharacterSelected,
  });

  final int stageNumber;
  final Difficulty difficulty;
  final GameMode mode;
  final int? practiceSpellPhaseIndex;
  final StorageService storageService;
  final AudioService audioService;
  final PlayableCharacter initialCharacter;
  final ValueChanged<PlayableCharacter>? onCharacterSelected;

  static String _styleTagFor(PlayableCharacter character) => switch (character) {
        PlayableCharacter.rei => 'GUIADO',
        PlayableCharacter.kuroha => 'LÁSER',
        PlayableCharacter.sakuya => 'ABANICO',
        PlayableCharacter.homura => 'EXPLOSIVO',
        PlayableCharacter.suiren => 'REBOTE',
        PlayableCharacter.yomi => 'PERFORANTE',
      };

  @override
  Widget build(BuildContext context) {
    final stage = StagesCatalog.byNumber(stageNumber);
    final spellPhase = practiceSpellPhaseIndex != null
        ? stage.boss.phases[practiceSpellPhaseIndex!
            .clamp(0, stage.boss.phases.length - 1)]
        : null;
    final headerText = spellPhase != null
        ? 'Práctica Spell (${difficulty.label}) · ${spellPhase.title}'
        : (mode.isArcade
            ? 'Arcade (${difficulty.label}) · Actos I → VI'
            : '${difficulty.label} · ${stage.sectorName} (${stage.title})');

    return ShrineSubmenuScaffold(
      title: 'ELIGE TU PERSONAJE',
      subtitle: headerText,
      accentColor: HypergridTheme.crimsonGlow,
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 22),
        itemCount: PlayableCharacter.values.length,
        separatorBuilder: (_, _) => const SizedBox(height: 11),
        itemBuilder: (context, index) {
          final character = PlayableCharacter.values[index];
          return _CharacterCard(
            character: character,
            styleTag: _styleTagFor(character),
            highlighted: character == initialCharacter,
            onTap: () {
              onCharacterSelected?.call(character);
              Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) => GameScreen(
                    stageNumber: stageNumber,
                    difficulty: difficulty,
                    mode: mode,
                    character: character,
                    practiceSpellPhaseIndex: practiceSpellPhaseIndex,
                    storageService: storageService,
                    audioService: audioService,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _CharacterCard extends StatelessWidget {
  const _CharacterCard({
    required this.character,
    required this.styleTag,
    required this.highlighted,
    required this.onTap,
  });

  final PlayableCharacter character;
  final String styleTag;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Color(character.primaryColorArgb);
    final secondary = Color(character.secondaryColorArgb);

    return ShrinePanel(
      accent: primary,
      highlighted: highlighted,
      padding: const EdgeInsets.all(13),
      onTap: onTap,
      backgroundWidget: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              primary.withValues(alpha: 0.14),
              Colors.transparent,
            ],
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ShrinePortraitMedallion(
            assetPath: character.spriteAsset,
            accent: primary,
            size: 66,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      character.name.toUpperCase(),
                      style: TextStyle(
                        fontFamily: 'serif',
                        color: primary,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: primary.withValues(alpha: 0.55),
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        styleTag,
                        style: TextStyle(
                          color: primary,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  character.title,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: HypergridTheme.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.bolt_rounded, color: secondary, size: 14),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '${character.shotName} — ${character.shotDescription}',
                        style: const TextStyle(
                          color: HypergridTheme.parchment,
                          fontSize: 11,
                          height: 1.28,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.auto_awesome_rounded, color: primary, size: 14),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Bomba: ${character.bombName} — ${character.bombDescription}',
                        style: const TextStyle(
                          color: HypergridTheme.textMuted,
                          fontSize: 10.5,
                          height: 1.28,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Icon(Icons.play_arrow_rounded, color: primary, size: 26),
        ],
      ),
    );
  }
}
