import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../domain/models/save_data.dart';
import '../../services/audio_service.dart';
import '../../services/storage_service.dart';
import '../widgets/shrine_chrome.dart';
import 'how_to_play_screen.dart';

/// Ajustes locales de sensibilidad táctil, audio y experiencia (RF-20, RNF-06, MNT-06, MNT-18).
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.storageService,
    required this.audioService,
  });

  final StorageService storageService;
  final AudioService audioService;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late SettingsData _settings;

  @override
  void initState() {
    super.initState();
    _settings = widget.storageService.data.settings;
  }

  Future<void> _save(SettingsData next) async {
    setState(() => _settings = next);
    await widget.storageService.updateSettings(next);
    await widget.audioService.applySettings(next);
  }

  Future<void> _confirmResetProgress() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: HypergridTheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: HypergridTheme.gold.withValues(alpha: 0.65),
            width: 1.4,
          ),
        ),
        title: const Text(
          'Reiniciar progreso',
          style: TextStyle(
            fontFamily: 'serif',
            color: HypergridTheme.goldBright,
            fontWeight: FontWeight.w900,
          ),
        ),
        content: const Text(
          'Se borrarán los puntajes máximos y escenarios desbloqueados en este dispositivo. Tus ajustes de sensibilidad y audio se conservarán.',
          style: TextStyle(color: HypergridTheme.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'CANCELAR',
              style: TextStyle(color: HypergridTheme.textMuted),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: HypergridTheme.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('BORRAR PROGRESO'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await widget.storageService.resetAllProgress();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Progreso reiniciado.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ShrineSubmenuScaffold(
      title: 'AJUSTES',
      subtitle: 'Configuración del Santuario y Audio',
      accentColor: HypergridTheme.gold,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 22),
        children: [
          const ShrineOrnamentDivider(
            label: 'CONTROLES Y AUDIO',
            accent: HypergridTheme.goldBright,
          ),
          const SizedBox(height: 8),
          _SliderCard(
            icon: Icons.touch_app_rounded,
            title: 'Sensibilidad táctil (arrastre)',
            subtitle:
                '${_settings.touchSensitivity.toStringAsFixed(2)}× (Modo Focus reduce a 45 %)',
            value: _settings.touchSensitivity,
            min: SettingsData.minSensitivity,
            max: SettingsData.maxSensitivity,
            accent: HypergridTheme.gold,
            onChanged: (v) => _save(_settings.copyWith(touchSensitivity: v)),
          ),
          const SizedBox(height: 11),
          _SliderCard(
            icon: Icons.music_note_rounded,
            title: 'Volumen de música',
            subtitle: '${(_settings.musicVolume * 100).round()} %',
            value: _settings.musicVolume,
            min: 0.0,
            max: 1.0,
            accent: HypergridTheme.crimsonGlow,
            onChanged: (v) => _save(_settings.copyWith(musicVolume: v)),
          ),
          const SizedBox(height: 11),
          _SliderCard(
            icon: Icons.graphic_eq_rounded,
            title: 'Volumen de efectos (SFX)',
            subtitle: '${(_settings.sfxVolume * 100).round()} %',
            value: _settings.sfxVolume,
            min: 0.0,
            max: 1.0,
            accent: HypergridTheme.amber,
            onChanged: (v) => _save(_settings.copyWith(sfxVolume: v)),
            trailing: TextButton.icon(
              onPressed: () => widget.audioService.playSfx(SfxEffect.spell),
              icon: const Icon(
                Icons.volume_up,
                size: 18,
                color: HypergridTheme.goldBright,
              ),
              label: const Text(
                'Probar',
                style: TextStyle(color: HypergridTheme.goldBright),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const ShrineOrnamentDivider(
            label: 'COMBATE Y EXPERIENCIA',
            accent: HypergridTheme.crimsonGlow,
          ),
          const SizedBox(height: 8),
          _ToggleCard(
            icon: Icons.vibration_rounded,
            title: 'Vibración háptica',
            subtitle: 'Pulso táctil en bombas, golpes, fases y 1UP',
            value: _settings.hapticsEnabled,
            accent: HypergridTheme.gold,
            onChanged: (v) => _save(_settings.copyWith(hapticsEnabled: v)),
          ),
          const SizedBox(height: 10),
          _ToggleCard(
            icon: Icons.waves_rounded,
            title: 'Sacudida de cámara (Screen Shake)',
            subtitle: 'Impacto breve en bombas y cambios de fase',
            value: _settings.screenShakeEnabled,
            accent: HypergridTheme.crimsonGlow,
            onChanged: (v) => _save(_settings.copyWith(screenShakeEnabled: v)),
          ),
          const SizedBox(height: 10),
          _ToggleCard(
            icon: Icons.speed_rounded,
            title: 'Mostrar monitor de FPS',
            subtitle: 'Muestra FPS reales y proyectiles activos en partida',
            value: _settings.showFpsCounter,
            accent: HypergridTheme.emerald,
            onChanged: (v) => _save(_settings.copyWith(showFpsCounter: v)),
          ),
          const SizedBox(height: 10),
          _ToggleCard(
            icon: Icons.chat_bubble_outline_rounded,
            title: 'Diálogos previos a jefes',
            subtitle:
                'Conversación breve antes del jefe en Campaña (omitidos en Arcade)',
            value: _settings.bossDialoguesEnabled,
            accent: HypergridTheme.amber,
            onChanged: (v) =>
                _save(_settings.copyWith(bossDialoguesEnabled: v)),
          ),
          const SizedBox(height: 16),
          const ShrineOrnamentDivider(
            label: 'GUÍA Y DATOS',
            accent: HypergridTheme.gold,
          ),
          const SizedBox(height: 8),
          ShrinePanel(
            accent: HypergridTheme.gold,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const HowToPlayScreen(),
                ),
              );
            },
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.help_outline_rounded,
                  color: HypergridTheme.goldBright,
                  size: 20,
                ),
                SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'CÓMO JUGAR (GUÍA DE CONTROLES)',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'serif',
                      color: HypergridTheme.goldBright,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          ShrinePanel(
            accent: HypergridTheme.danger,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            onTap: _confirmResetProgress,
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.delete_outline_rounded,
                  color: HypergridTheme.danger,
                  size: 20,
                ),
                SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'REINICIAR PROGRESO Y RÉCORDS',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'serif',
                      color: HypergridTheme.danger,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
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

class _SliderCard extends StatelessWidget {
  const _SliderCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.min,
    required this.max,
    required this.accent,
    required this.onChanged,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final double value;
  final double min;
  final double max;
  final Color accent;
  final ValueChanged<double> onChanged;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return ShrinePanel(
      accent: accent,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.16),
                  border: Border.all(color: accent.withValues(alpha: 0.65)),
                ),
                child: Icon(icon, color: accent, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'serif',
                        color: HypergridTheme.parchment,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: accent,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            activeColor: accent,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _ToggleCard extends StatelessWidget {
  const _ToggleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.accent,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final Color accent;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return ShrinePanel(
      accent: accent,
      highlighted: value,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: 0.16),
              border: Border.all(color: accent.withValues(alpha: 0.65)),
            ),
            child: Icon(icon, color: accent, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'serif',
                    color: HypergridTheme.parchment,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: HypergridTheme.textMuted,
                    fontSize: 11.2,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeThumbColor: accent,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
