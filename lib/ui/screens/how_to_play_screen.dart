import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../widgets/shrine_chrome.dart';

/// Tutorial básico de controles táctiles multitouch y mecánicas de combate (MNT-16, MNT-18).
class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ShrineSubmenuScaffold(
      title: 'CÓMO JUGAR',
      subtitle: 'Guía rápida del Santuario · Controles en Android',
      accentColor: HypergridTheme.goldBright,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 22),
        children: [
          // Resumen visual rápido de los 3 gestos multitouch
          ShrinePanel(
            accent: HypergridTheme.gold,
            highlighted: true,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            child: Row(
              children: const [
                Expanded(
                  child: _GestureMiniBadge(
                    icon: Icons.touch_app_rounded,
                    accent: HypergridTheme.goldBright,
                    label: '1 dedo',
                    detail: 'Mover + Tirar',
                  ),
                ),
                Expanded(
                  child: _GestureMiniBadge(
                    icon: Icons.center_focus_strong_rounded,
                    accent: HypergridTheme.crimsonGlow,
                    label: '2.º dedo',
                    detail: 'Modo Focus',
                  ),
                ),
                Expanded(
                  child: _GestureMiniBadge(
                    icon: Icons.auto_awesome_rounded,
                    accent: HypergridTheme.amber,
                    label: '2× 2.º dedo',
                    detail: 'Spell Bomba',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const _GuideCard(
            romanNumeral: 'I',
            icon: Icons.touch_app_rounded,
            accent: HypergridTheme.goldBright,
            title: '1. Un dedo: mover y disparar',
            body:
                'Arrastra libremente en cualquier parte de la pantalla. Tu movimiento es relativo al dedo y el disparo es automático mientras mantengas el toque.',
          ),
          const SizedBox(height: 10),
          const _GuideCard(
            romanNumeral: 'II',
            icon: Icons.center_focus_strong_rounded,
            accent: HypergridTheme.crimsonGlow,
            title: '2. Segundo dedo mantenido: Modo FOCUS',
            body:
                'Apoya un segundo dedo sin soltar el primero para moverte al 45 % de velocidad, resaltar el núcleo de tu hitbox, mostrar el anillo de graze y concentrar el disparo.',
          ),
          const SizedBox(height: 10),
          const _GuideCard(
            romanNumeral: 'III',
            icon: Icons.auto_awesome_rounded,
            accent: HypergridTheme.amber,
            title: '3. Doble toque del 2.º dedo: BOMBA',
            body:
                'Toca dos veces rápido con el segundo dedo para activar la técnica especial de tu personaje: limpia todas las balas enemigas en pantalla y daña a los enemigos.',
          ),
          const SizedBox(height: 10),
          const _GuideCard(
            romanNumeral: 'IV',
            icon: Icons.bolt_rounded,
            accent: Color(0xFF7DD3FC),
            title: '4. Poder (1.00 → 4.00) y recolección',
            body:
                'Recoge talismanes de Poder al derrotar enemigos para ampliar tus disparos. Se atraen automáticamente al acercarte, al usar FOCUS o al subir a la línea superior.',
          ),
          const SizedBox(height: 10),
          const _GuideCard(
            romanNumeral: 'V',
            icon: Icons.shield_moon_rounded,
            accent: HypergridTheme.emerald,
            title: '5. Graze, Spell Cards y Modo Arcade 1CC',
            body:
                'Rozar balas sin tocar el centro (Graze) multiplica tu puntaje. Vencer una Spell Card sin morir ni usar bomba otorga bono limpio. En Arcade avanzas del Acto I al VI sin créditos ganando vidas extra (1UP).',
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: HypergridTheme.crimson,
              foregroundColor: HypergridTheme.parchment,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(
                  color: HypergridTheme.goldBright,
                  width: 1.3,
                ),
              ),
            ),
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(
              'ENTENDIDO',
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: 15,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GestureMiniBadge extends StatelessWidget {
  const _GestureMiniBadge({
    required this.icon,
    required this.accent,
    required this.label,
    required this.detail,
  });

  final IconData icon;
  final Color accent;
  final String label;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: accent, size: 22),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'serif',
            color: accent,
            fontSize: 11,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          detail,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: HypergridTheme.textMuted,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _GuideCard extends StatelessWidget {
  const _GuideCard({
    required this.romanNumeral,
    required this.icon,
    required this.accent,
    required this.title,
    required this.body,
  });

  final String romanNumeral;
  final IconData icon;
  final Color accent;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return ShrinePanel(
      accent: accent,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      accent.withValues(alpha: 0.28),
                      const Color(0xE8130714),
                    ],
                  ),
                  border: Border.all(color: accent.withValues(alpha: 0.72)),
                ),
                child: Icon(icon, color: accent, size: 20),
              ),
              const SizedBox(height: 4),
              Text(
                romanNumeral,
                style: TextStyle(
                  fontFamily: 'serif',
                  color: accent.withValues(alpha: 0.85),
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'serif',
                    color: accent,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(
                    color: HypergridTheme.parchment,
                    fontSize: 11.8,
                    height: 1.42,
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
