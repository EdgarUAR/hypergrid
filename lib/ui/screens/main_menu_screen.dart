import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../domain/models/difficulty.dart';
import '../../services/audio_service.dart';
import '../../services/storage_service.dart';
import 'game_screen.dart';
import 'high_scores_screen.dart';
import 'settings_screen.dart';
import 'stage_select_screen.dart';

/// Menú principal Cyber-Danmaku de Hypergrid (RF-01, RF-02).
class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({
    super.key,
    required this.storageService,
    required this.audioService,
  });

  final StorageService storageService;
  final AudioService audioService;

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen> {
  Difficulty _selectedDifficulty = Difficulty.normal;

  @override
  void initState() {
    super.initState();
    widget.audioService.playBgm(BgmTrack.menu);
  }

  Future<void> _openAndRefresh(Widget screen) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final save = widget.storageService.data;
    final unlocked = save.unlockedStageMax;
    final defeatedCount =
        save.defeatedBosses[_selectedDifficulty]?.length ?? 0;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const CustomPaint(painter: _MenuGridPainter()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 14,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Spacer(flex: 1),
                  // Emblema y título HYPERGRID
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: HypergridTheme.cyan.withValues(alpha: 0.6),
                        ),
                        color: HypergridTheme.cyan.withValues(alpha: 0.1),
                      ),
                      child: const Text(
                        'CYBER-DANMAKU · ANDROID',
                        style: TextStyle(
                          color: HypergridTheme.cyan,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.8,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'HYPERGRID',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 42,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 5.0,
                      shadows: [
                        Shadow(color: HypergridTheme.cyan, blurRadius: 20),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '6 Sectores · 6 Jefes · 36 Fases de Patrones',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: HypergridTheme.textMuted.withValues(alpha: 0.9),
                      fontSize: 13,
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 26),

                  // Selector de dificultad rápido (RF-02, D-02)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: HypergridTheme.surface.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'DIFICULTAD',
                              style: TextStyle(
                                color: HypergridTheme.textMuted,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.2,
                              ),
                            ),
                            Text(
                              'Capacidad: ${_selectedDifficulty.enemyBulletPoolCapacity} balas',
                              style: const TextStyle(
                                color: HypergridTheme.cyan,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: Difficulty.values.map((d) {
                            final selected = d == _selectedDifficulty;
                            final accent = switch (d) {
                              Difficulty.easy => HypergridTheme.emerald,
                              Difficulty.normal => HypergridTheme.cyan,
                              Difficulty.hard => HypergridTheme.magenta,
                            };
                            return Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  right: d == Difficulty.hard ? 0 : 8,
                                ),
                                child: GestureDetector(
                                  onTap: () => setState(
                                    () => _selectedDifficulty = d,
                                  ),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 140),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? accent.withValues(alpha: 0.22)
                                          : HypergridTheme.bg,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: selected
                                            ? accent
                                            : Colors.white12,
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
                                        fontSize: 12,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${_selectedDifficulty.description} · Jefes derrotados: $defeatedCount/6',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: HypergridTheme.textMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  _MenuButton(
                    icon: Icons.play_arrow_rounded,
                    label: 'JUGAR CAMPAÑA (SECTOR $unlocked/6)',
                    accent: HypergridTheme.cyan,
                    primary: true,
                    onTap: () => _openAndRefresh(
                      GameScreen(
                        stageNumber: unlocked,
                        difficulty: _selectedDifficulty,
                        storageService: widget.storageService,
                        audioService: widget.audioService,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _MenuButton(
                    icon: Icons.grid_view_rounded,
                    label: 'SELECCIONAR ESCENARIO',
                    accent: HypergridTheme.magenta,
                    onTap: () => _openAndRefresh(
                      StageSelectScreen(
                        initialDifficulty: _selectedDifficulty,
                        storageService: widget.storageService,
                        audioService: widget.audioService,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _MenuButton(
                    icon: Icons.emoji_events_outlined,
                    label: 'PUNTAJES MÁXIMOS',
                    accent: HypergridTheme.amber,
                    onTap: () => _openAndRefresh(
                      HighScoresScreen(storageService: widget.storageService),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _MenuButton(
                    icon: Icons.tune_rounded,
                    label: 'AJUSTES',
                    accent: Colors.white70,
                    onTap: () => _openAndRefresh(
                      SettingsScreen(
                        storageService: widget.storageService,
                        audioService: widget.audioService,
                      ),
                    ),
                  ),
                  const Spacer(flex: 2),
                  const SizedBox(height: 10),
                  const Text(
                    '1 dedo: mover · 2.º dedo: mantener FOCUS · Doble toque 2.º dedo: BOMBA',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: HypergridTheme.textMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  const _MenuButton({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
    this.primary = false,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: Material(
        color: primary ? accent : HypergridTheme.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: primary ? accent : accent.withValues(alpha: 0.55),
                width: primary ? 2.0 : 1.2,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  color: primary ? HypergridTheme.bg : accent,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: TextStyle(
                    color: primary ? HypergridTheme.bg : Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.0,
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

class _MenuGridPainter extends CustomPainter {
  const _MenuGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = HypergridTheme.bg;
    canvas.drawRect(Offset.zero & size, bg);

    final grid = Paint()
      ..color = HypergridTheme.cyan.withValues(alpha: 0.08)
      ..strokeWidth = 1.0;

    const step = 36.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
