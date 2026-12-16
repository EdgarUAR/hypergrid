import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../domain/content/stages_catalog.dart';
import '../../domain/models/difficulty.dart';
import '../../domain/models/game_mode.dart';
import '../../domain/models/playable_character.dart';
import '../../services/audio_service.dart';
import '../../services/storage_service.dart';
import 'game_screen.dart';

/// Selector de los 6 personajes jugables tras elegir dificultad o escenario (MNT-15).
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

    return Scaffold(
      backgroundColor: HypergridTheme.bg,
      appBar: AppBar(
        title: const Text('ELIGE TU PERSONAJE'),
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
            decoration: BoxDecoration(color: Color(0xBD09040C)),
          ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Text(
                    headerText,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'serif',
                      color: HypergridTheme.goldBright,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      shadows: [Shadow(color: Colors.black, blurRadius: 6)],
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
                    itemCount: PlayableCharacter.values.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final character = PlayableCharacter.values[index];
                      return _CharacterCard(
                        character: character,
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
                                practiceSpellPhaseIndex:
                                    practiceSpellPhaseIndex,
                                storageService: storageService,
                                audioService: audioService,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CharacterCard extends StatelessWidget {
  const _CharacterCard({
    required this.character,
    required this.highlighted,
    required this.onTap,
  });

  final PlayableCharacter character;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Color(character.primaryColorArgb);
    final secondary = Color(character.secondaryColorArgb);

    return Material(
      color: HypergridTheme.surface.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        splashColor: primary.withValues(alpha: 0.25),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: highlighted ? primary : primary.withValues(alpha: 0.55),
              width: highlighted ? 1.9 : 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: primary.withValues(alpha: highlighted ? 0.20 : 0.08),
                blurRadius: 12,
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 64,
                height: 64,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      primary.withValues(alpha: 0.28),
                      const Color(0xFF140716),
                    ],
                  ),
                  border: Border.all(color: primary, width: 1.4),
                ),
                child: Image.asset(
                  character.spriteAsset,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => Icon(
                    Icons.auto_awesome,
                    color: primary,
                    size: 28,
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
                          character.name.toUpperCase(),
                          style: TextStyle(
                            fontFamily: 'serif',
                            color: primary,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            character.title,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: HypergridTheme.textMuted,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Disparo: ${character.shotName}',
                      style: TextStyle(
                        color: secondary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      character.shotDescription,
                      style: const TextStyle(
                        color: HypergridTheme.parchment,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Bomba: ${character.bombName} — ${character.bombDescription}',
                      style: const TextStyle(
                        color: HypergridTheme.textMuted,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.play_arrow_rounded, color: primary, size: 26),
            ],
          ),
        ),
      ),
    );
  }
}
