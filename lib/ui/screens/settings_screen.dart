import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../domain/models/save_data.dart';
import '../../services/audio_service.dart';
import '../../services/storage_service.dart';

/// Ajustes locales de sensibilidad táctil y volumen (RF-20, RNF-06).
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
        title: const Text('Reiniciar progreso'),
        content: const Text(
          'Se borrarán los puntajes máximos y escenarios desbloqueados en este dispositivo. Tus ajustes de sensibilidad y audio se conservarán.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('CANCELAR'),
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
    return Scaffold(
      appBar: AppBar(title: const Text('AJUSTES')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _SliderCard(
              title: 'Sensibilidad táctil (arrastre)',
              subtitle:
                  '${_settings.touchSensitivity.toStringAsFixed(2)}× (Modo Focus reduce a 45 %)',
              value: _settings.touchSensitivity,
              min: SettingsData.minSensitivity,
              max: SettingsData.maxSensitivity,
              accent: HypergridTheme.cyan,
              onChanged: (v) => _save(_settings.copyWith(touchSensitivity: v)),
            ),
            const SizedBox(height: 12),
            _SliderCard(
              title: 'Volumen de música',
              subtitle: '${(_settings.musicVolume * 100).round()} %',
              value: _settings.musicVolume,
              min: 0.0,
              max: 1.0,
              accent: HypergridTheme.magenta,
              onChanged: (v) => _save(_settings.copyWith(musicVolume: v)),
            ),
            const SizedBox(height: 12),
            _SliderCard(
              title: 'Volumen de efectos (SFX)',
              subtitle: '${(_settings.sfxVolume * 100).round()} %',
              value: _settings.sfxVolume,
              min: 0.0,
              max: 1.0,
              accent: HypergridTheme.amber,
              onChanged: (v) => _save(_settings.copyWith(sfxVolume: v)),
              trailing: TextButton.icon(
                onPressed: () => widget.audioService.playSfx(SfxEffect.spell),
                icon: const Icon(Icons.volume_up, size: 18),
                label: const Text('Probar'),
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: HypergridTheme.danger,
                side: const BorderSide(color: HypergridTheme.danger),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _confirmResetProgress,
              icon: const Icon(Icons.delete_outline),
              label: const Text(
                'REINICIAR PROGRESO Y RÉCORDS',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SliderCard extends StatelessWidget {
  const _SliderCard({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.min,
    required this.max,
    required this.accent,
    required this.onChanged,
    this.trailing,
  });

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
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HypergridTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(color: accent, fontSize: 12),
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
