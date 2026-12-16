import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Tutorial básico de controles táctiles multitouch y mecánicas de combate (MNT-16).
class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HypergridTheme.bg,
      appBar: AppBar(
        title: const Text('CÓMO JUGAR'),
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
            decoration: BoxDecoration(color: Color(0xC809040C)),
          ),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
              children: [
                const Text(
                  'Guía rápida del Santuario · Controles en Android',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'serif',
                    color: HypergridTheme.goldBright,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 14),
                const _GuideCard(
                  icon: Icons.touch_app_rounded,
                  accent: HypergridTheme.goldBright,
                  title: '1. Un dedo: mover y disparar',
                  body:
                      'Arrastra libremente en cualquier parte de la pantalla. Tu movimiento es relativo al dedo y el disparo es automático mientras mantengas el toque.',
                ),
                const SizedBox(height: 10),
                const _GuideCard(
                  icon: Icons.center_focus_strong_rounded,
                  accent: HypergridTheme.crimsonGlow,
                  title: '2. Segundo dedo mantenido: Modo FOCUS',
                  body:
                      'Apoya un segundo dedo sin soltar el primero para moverte al 45 % de velocidad, resaltar el núcleo de tu hitbox, mostrar el anillo de graze y concentrar el disparo.',
                ),
                const SizedBox(height: 10),
                const _GuideCard(
                  icon: Icons.auto_awesome_rounded,
                  accent: HypergridTheme.amber,
                  title: '3. Doble toque del 2.º dedo: BOMBA',
                  body:
                      'Toca dos veces rápido con el segundo dedo para activar la técnica especial de tu personaje: limpia todas las balas enemigas en pantalla y daña a los enemigos.',
                ),
                const SizedBox(height: 10),
                const _GuideCard(
                  icon: Icons.bolt_rounded,
                  accent: Color(0xFF7DD3FC),
                  title: '4. Poder (1.00 → 4.00) y recolección',
                  body:
                      'Recoge talismanes de Poder al derrotar enemigos para ampliar tus disparos. Se atraen automáticamente al acercarte, al usar FOCUS o al subir a la línea superior.',
                ),
                const SizedBox(height: 10),
                const _GuideCard(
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
                        width: 1.2,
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
          ),
        ],
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  const _GuideCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HypergridTheme.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.45), width: 1.2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: 0.16),
              border: Border.all(color: accent.withValues(alpha: 0.6)),
            ),
            child: Icon(icon, color: accent, size: 22),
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
