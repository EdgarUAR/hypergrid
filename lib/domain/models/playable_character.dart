/// Elenco oficial de los 6 personajes jugables de Hypergrid con disparo y bomba únicos (MNT-15).
enum PlayableCharacter {
  rei(
    id: 'rei',
    name: 'Rei',
    title: 'Miko del Umbral',
    spriteAsset: 'assets/images/sprites/player_miko.png',
    primaryColorArgb: 0xFFFFD584,
    secondaryColorArgb: 0xFF7DD3FC,
    shotName: 'Ofudas + Cristales Guiados',
    shotDescription: 'Ofudas frontales y cristales que persiguen enemigos en modo normal.',
    bombName: 'Sello Fantasma',
    bombDescription: '6 orbes carmesí giratorios que limpian balas y detonan sobre el jefe.',
    fireIntervalSec: 0.09,
    moveSpeedMultiplier: 1.00,
    bombDurationSec: 1.55,
  ),
  kuroha(
    id: 'kuroha',
    name: 'Kuroha',
    title: 'Bruja Estelar',
    spriteAsset: 'assets/images/sprites/player_kuroha.png',
    primaryColorArgb: 0xFFFDE047,
    secondaryColorArgb: 0xFFC084FC,
    shotName: 'Estrellas + Láser Estelar',
    shotDescription: 'Rayo frontal concentrado de altísimo daño directo contra jefes.',
    bombName: 'Chispa Maestra',
    bombDescription: 'Columna láser masiva vertical que pulveriza balas y barra del jefe.',
    fireIntervalSec: 0.085,
    moveSpeedMultiplier: 1.06,
    bombDurationSec: 1.75,
  ),
  sakuya(
    id: 'sakuya',
    name: 'Sakuya-Hime',
    title: 'Doncella Plateada',
    spriteAsset: 'assets/images/sprites/player_sakuya.png',
    primaryColorArgb: 0xFF93C5FD,
    secondaryColorArgb: 0xFFE2E8F0,
    shotName: 'Dagas Lunares en Abanico',
    shotDescription: 'Cobertura total en abanico amplio; ráfaga plateada veloz en Focus.',
    bombName: 'Reloj Lunar',
    bombDescription: 'Detiene y borra proyectiles convirtiéndolos en bono extra + ráfaga radial.',
    fireIntervalSec: 0.078,
    moveSpeedMultiplier: 1.08,
    bombDurationSec: 1.65,
  ),
  homura(
    id: 'homura',
    name: 'Homura',
    title: 'Monje de la Llama',
    spriteAsset: 'assets/images/sprites/player_homura.png',
    primaryColorArgb: 0xFFFF7849,
    secondaryColorArgb: 0xFFFFD166,
    shotName: 'Esferas Ígneas Explosivas',
    shotDescription: 'Impactos con onda expansiva que barren grupos enteros de enemigos.',
    bombName: 'Pilar del Fénix',
    bombDescription: 'Columnas de fuego expansivas que limpian la arena y queman al jefe.',
    fireIntervalSec: 0.105,
    moveSpeedMultiplier: 0.96,
    bombDurationSec: 1.70,
  ),
  suiren(
    id: 'suiren',
    name: 'Suiren',
    title: 'Espíritu de Jade',
    spriteAsset: 'assets/images/sprites/player_suiren.png',
    primaryColorArgb: 0xFF34D399,
    secondaryColorArgb: 0xFF67E8F9,
    shotName: 'Hojas de Jade Danzantes',
    shotDescription: 'Ráfagas veloces curvas con rebote lateral y alta agilidad al esquivar.',
    bombName: 'Tormenta de Bambú',
    bombDescription: 'Vórtice esmeralda protector que barre proyectiles y dispara hojas.',
    fireIntervalSec: 0.075,
    moveSpeedMultiplier: 1.12,
    bombDurationSec: 1.60,
  ),
  yomi(
    id: 'yomi',
    name: 'Yomi',
    title: 'Oráculo del Eclipse',
    spriteAsset: 'assets/images/sprites/player_yomi.png',
    primaryColorArgb: 0xFFA855F7,
    secondaryColorArgb: 0xFFF472B6,
    shotName: 'Rayos Gemelos Perforantes',
    shotDescription: 'Lanzas astrales que atraviesan múltiples enemigos en columna.',
    bombName: 'Eclipse Total',
    bombDescription: 'Singularidad central que absorbe balas enemigas y estalla en pulso final.',
    fireIntervalSec: 0.10,
    moveSpeedMultiplier: 0.98,
    bombDurationSec: 1.80,
  );

  const PlayableCharacter({
    required this.id,
    required this.name,
    required this.title,
    required this.spriteAsset,
    required this.primaryColorArgb,
    required this.secondaryColorArgb,
    required this.shotName,
    required this.shotDescription,
    required this.bombName,
    required this.bombDescription,
    required this.fireIntervalSec,
    required this.moveSpeedMultiplier,
    required this.bombDurationSec,
  });

  final String id;
  final String name;
  final String title;
  final String spriteAsset;
  final int primaryColorArgb;
  final int secondaryColorArgb;
  final String shotName;
  final String shotDescription;
  final String bombName;
  final String bombDescription;
  final double fireIntervalSec;
  final double moveSpeedMultiplier;
  final double bombDurationSec;

  /// Resuelve un personaje por [id], devolviendo [PlayableCharacter.rei] como respaldo seguro.
  static PlayableCharacter byId(String? id) {
    for (final c in values) {
      if (c.id == id) return c;
    }
    return PlayableCharacter.rei;
  }
}
