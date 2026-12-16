import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../game/hud_snapshot.dart';

/// Overlay de diálogo previo al combate contra cada jefe en Campaña (MNT-17).
class BossDialogueOverlay extends StatelessWidget {
  const BossDialogueOverlay({
    super.key,
    required this.hud,
    required this.onAdvance,
    required this.onSkip,
  });

  final HudSnapshot hud;
  final VoidCallback onAdvance;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    if (hud.playState != GamePlayState.dialogue || hud.dialogueTotal <= 0) {
      return const SizedBox.shrink();
    }

    final bossColor = Color(hud.themeColorArgb);
    final playerColor = Color(hud.character.primaryColorArgb);
    final speakerAccent = hud.dialogueIsBoss ? bossColor : playerColor;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onAdvance,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0x2808030C),
              Color(0x8808030C),
              Color(0xE008030C),
            ],
            stops: [0.0, 0.55, 1.0],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Retratos enfrentados de personaje y jefe
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _PortraitCard(
                      assetPath: hud.character.spriteAsset,
                      label: hud.character.name,
                      accent: playerColor,
                      active: !hud.dialogueIsBoss,
                    ),
                    _PortraitCard(
                      assetPath: 'assets/images/sprites/boss_${hud.stageNumber}.png',
                      label: hud.bossName,
                      accent: bossColor,
                      active: hud.dialogueIsBoss,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Caja de diálogo estilo Crimson Shrine
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
                  decoration: BoxDecoration(
                    color: HypergridTheme.surface.withValues(alpha: 0.96),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: HypergridTheme.gold.withValues(alpha: 0.85),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: speakerAccent.withValues(alpha: 0.24),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: speakerAccent.withValues(alpha: 0.20),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: speakerAccent),
                            ),
                            child: Text(
                              hud.dialogueSpeaker.toUpperCase(),
                              style: TextStyle(
                                fontFamily: 'serif',
                                color: speakerAccent,
                                fontSize: 12,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: onSkip,
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'SALTAR',
                              style: TextStyle(
                                fontFamily: 'serif',
                                color: HypergridTheme.goldBright,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.9,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        hud.dialogueText,
                        style: const TextStyle(
                          color: HypergridTheme.parchment,
                          fontSize: 14.5,
                          height: 1.38,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Text(
                            '${hud.dialogueIndex + 1}/${hud.dialogueTotal}',
                            style: const TextStyle(
                              color: HypergridTheme.gold,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Spacer(),
                          const Text(
                            'Toca para continuar ▸',
                            style: TextStyle(
                              color: HypergridTheme.textMuted,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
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

class _PortraitCard extends StatelessWidget {
  const _PortraitCard({
    required this.assetPath,
    required this.label,
    required this.accent,
    required this.active,
  });

  final String assetPath;
  final String label;
  final Color accent;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: active ? 1.0 : 0.90,
      duration: const Duration(milliseconds: 160),
      child: AnimatedOpacity(
        opacity: active ? 1.0 : 0.48,
        duration: const Duration(milliseconds: 160),
        child: Container(
          width: 96,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: HypergridTheme.surface.withValues(alpha: 0.90),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: active ? accent : Colors.white24,
              width: active ? 1.8 : 1.0,
            ),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.26),
                      blurRadius: 14,
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 68,
                width: 68,
                child: Image.asset(
                  assetPath,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => Icon(
                    Icons.auto_awesome,
                    color: accent,
                    size: 32,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'serif',
                  color: active ? accent : HypergridTheme.textMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
