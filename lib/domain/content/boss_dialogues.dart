import '../models/playable_character.dart';
import 'stages_catalog.dart';

/// Línea individual de diálogo previo al combate contra un jefe (MNT-17).
class DialogueLine {
  const DialogueLine({
    required this.isBoss,
    required this.speaker,
    required this.text,
  });

  final bool isBoss;
  final String speaker;
  final String text;
}

/// Catálogo oficial de 36 intercambios personalizados (6 jefes × 6 personajes) (MNT-17).
class BossDialoguesCatalog {
  const BossDialoguesCatalog._();

  static List<DialogueLine> linesFor({
    required int stageNumber,
    required PlayableCharacter character,
  }) {
    final safeStage = stageNumber.clamp(1, 6);
    final bossName = StagesCatalog.byNumber(safeStage).boss.name;
    final charName = character.name;
    final script = _scripts[safeStage]?[character];
    if (script == null || script.length != 3) {
      return [
        DialogueLine(
          isBoss: true,
          speaker: bossName,
          text: 'Nadie cruza este santuario sin probar su templo bajo la lluvia carmesí.',
        ),
        DialogueLine(
          isBoss: false,
          speaker: charName,
          text: 'Entonces despejaré la retícula con mis propios sellos.',
        ),
        DialogueLine(
          isBoss: true,
          speaker: bossName,
          text: '¡Veamos si resistes mis Spell Cards!',
        ),
      ];
    }

    return [
      DialogueLine(isBoss: true, speaker: bossName, text: script[0]),
      DialogueLine(isBoss: false, speaker: charName, text: script[1]),
      DialogueLine(isBoss: true, speaker: bossName, text: script[2]),
    ];
  }

  static const Map<int, Map<PlayableCharacter, List<String>>> _scripts = {
    // Acto I — KAGURA-01 (Guardiana del Torii)
    1: {
      PlayableCharacter.rei: [
        '¿Otra doncella carmesí cruzando el Torii al anochecer? Este umbral me pertenece.',
        'La retícula está alterando los sellos del santuario, Kagura. Apártate.',
        'Si buscas purificar el templo, ¡demuéstralo bailando entre mis ofudas!',
      ],
      PlayableCharacter.kuroha: [
        'Tu sombrero de estrella brilla demasiado para esta niebla, bruja errante.',
        'Vine tras la anomalía mágica del altar. ¿O prefieres probar mi láser estelar?',
        '¡Veremos si tus chispas iluminan algo cuando cierre las puertas del Torii!',
      ],
      PlayableCharacter.sakuya: [
        'Pasos silenciosos y dagas de plata... ¿eres mensajera de la Luna Roja?',
        'Solo abro camino hacia la cima. No tengo tiempo que perder en el umbral.',
        'Entonces congela este instante si puedes: ¡el Torii no cede paso gratis!',
      ],
      PlayableCharacter.homura: [
        'El aire arde a tu alrededor, monje. ¿Pretendes quemar los pilares sagrados?',
        'Mis llamas solo consumen la corrupción que infesta este santuario.',
        '¡Palabras audaces! ¡Choca tu fuego contra mi barrera carmesí!',
      ],
      PlayableCharacter.suiren: [
        'Hojas de jade flotando entre pilares rojos... qué brisa tan inquieta.',
        'El bosque entero siente el temblor del altar. Déjame investigar arriba.',
        'Primero tendrás que esquivar la danza inaugural del umbral, espíritu.',
      ],
      PlayableCharacter.yomi: [
        'Tus ojos ya vieron el eclipse detrás de la luna, ¿cierto, oráculo?',
        'La retícula se fractura desde el sexto sello. No puedes detener este presagio.',
        '¡El presagio empieza aquí! Cruza mi barrera si tu destino lo exige.',
      ],
    },

    // Acto II — HOTARU-IX (Tejedora de Llamas)
    2: {
      PlayableCharacter.rei: [
        'Cada linterna encendida teje un hilo de fuego en el sendero. Qué visita tan puntual.',
        'Tus llamas confunden a los espíritus menores. Calmaré este sendero.',
        '¡Nadie apaga mis faroles sin atravesar antes un vendaval de brasas!',
      ],
      PlayableCharacter.kuroha: [
        '¡Ah, la bruja que colecciona chispas! ¿Te atrae la luz de mis linternas?',
        'La luz dorada es linda, pero la mía corta hasta el cielo nocturno.',
        '¡Qué carácter! ¡Probemos qué brilla más intenso en la oscuridad!',
      ],
      PlayableCharacter.sakuya: [
        'Caminas entre brasas sin manchar tu plata... eres fría como el acero.',
        'El fuego no alcanza a quien mide cada segundo con precisión.',
        '¡Veamos qué tan rápido tictaquea tu reloj cuando encienda el sendero!',
      ],
      PlayableCharacter.homura: [
        '¿Otro maestro del fuego en mi pasaje? Mis linternas no comparten altar.',
        'Tu llama es inquieta y dispersa; te enseñaré la disciplina del fénix.',
        '¡Ja! ¡Que las cenizas decidan quién domina este sendero!',
      ],
      PlayableCharacter.suiren: [
        'Cuidado con tus hojas secas, espíritu del bosque; aquí todo arde pronto.',
        'El jade vivo no teme a tus chispas mientras siga danzando en el viento.',
        '¡Entonces baila rápido, porque mis linternas ya cerraron el círculo!',
      ],
      PlayableCharacter.yomi: [
        'Tus rayos púrpuras enfrían mis faroles... ¿por qué cargas tanta sombra?',
        'Porque tras tu luz dorada se oculta la verdadera grieta carmesí.',
        '¡Iluminaré hasta tu última sombra antes de dejarte subir!',
      ],
    },

    // Acto III — SUISEI-3 (Oráculo de Jade)
    3: {
      PlayableCharacter.rei: [
        'El bambú susurra tu nombre, miko. Tus pasos traen paz y tormenta a la vez.',
        'Los espejos del bosque están invertidos. Necesito cruzar hacia el pabellón.',
        'Lee la corriente de mis lanzas de jade y gánate el derecho a seguir.',
      ],
      PlayableCharacter.kuroha: [
        'Un bosque tan sereno no combina con cañones de magia estelar, bruja.',
        'No vine a meditar entre cañas verdes; ¡vine a romper el sello central!',
        'Entonces contempla cómo la geometría del jade desvía tus estrellas.',
      ],
      PlayableCharacter.sakuya: [
        'Tus dagas cortan el aire, pero el bambú se inclina y vuelve intacto.',
        'Ninguna ilusión resiste un abanico de plata lanzado sin vacilar.',
        '¡Prueba pues tu filo contra las espirales verdes del santuario!',
      ],
      PlayableCharacter.homura: [
        'Traes demasiado calor a este bosque antiguo, monje de la llama.',
        'No busco incendiar el santuario, solo abrir paso hacia la luna roja.',
        'Modera tu ímpetu bajo mi lluvia esmeralda, si es que puedes.',
      ],
      PlayableCharacter.suiren: [
        'Compartimos el aliento del jade, Suiren... mas elegiste servir al sello roto.',
        'Tú también escuchas al bosque, Suisei. ¿Por qué bloqueas el sendero?',
        'Porque solo quien supere la tormenta de cristal merece enfrentar la cima.',
      ],
      PlayableCharacter.yomi: [
        'Tu visión perfora las hojas y el futuro. Es un don peligroso, oráculo.',
        'Vi caer la retícula si nadie entra al altar esta noche.',
        '¡Entonces mide tu clarividencia contra el flujo eterno del jade!',
      ],
    },

    // Acto IV — BENI-V (Dama del Reflejo)
    4: {
      PlayableCharacter.rei: [
        'Bienvenido al Pabellón del Espejo, miko. Aquí cada bala regresa duplicada.',
        'Tus ilusiones solo alargan el caos del templo, Beni.',
        '¡Intenta golpearme sin herir primero a tu propio reflejo carmesí!',
      ],
      PlayableCharacter.kuroha: [
        '¡Oh! Un rayo dorado luciría espléndido rebotando entre mis mil cristales.',
        'Si tu espejo refleja mi chispa maestra, no quedará pabellón en pie.',
        '¡Atrévete a disparar y descubre qué lado del espejo manda aquí!',
      ],
      PlayableCharacter.sakuya: [
        'Cuchillos plateados contra cristales púrpuras... una danza digna de un salón real.',
        'Solo hay una luna verdadera; todos tus reflejos son copias frágiles.',
        '¡Demuéstralo antes de que mis cristales cubran todo el suelo!',
      ],
      PlayableCharacter.homura: [
        'Qué espectáculo tan vibrante: llamas ardientes reflejadas al infinito.',
        'Cada espejo que rompa apagará una ilusión de esta retícula.',
        '¡Cuidado con las esquirlas, monje! ¡Mis rebotes no perdonan descuidos!',
      ],
      PlayableCharacter.suiren: [
        '¿Te gusta rebotar proyectiles, espíritu ágil? Este pabellón es mi dominio.',
        'Conozco cada ángulo de rebote mejor que tus espejos empañados.',
        '¡Qué confianza! ¡Veamos quién domina la geometría imposible!',
      ],
      PlayableCharacter.yomi: [
        'Ni siquiera tu eclipse puede ocultarse cuando todo alrededor es espejo.',
        'Tus cristales muestran fragmentos; mis rayos atraviesan la ilusión entera.',
        '¡Atraviesa pues mis prismas carmesí sin perder el rumbo!',
      ],
    },

    // Acto V — TSUKUYOMI-0 (Centinela del Vacío)
    5: {
      PlayableCharacter.rei: [
        'Has llegado lejos, miko. Aquí la gravedad lunar obedece únicamente al vacío.',
        'Estoy a un paso del altar mayor. Mis sellos restaurarán el equilibrio.',
        '¡Resiste la atracción de las estrellas caídas antes de mirar a la Soberana!',
      ],
      PlayableCharacter.kuroha: [
        '¡Una bruja desafiando la escalera del eclipse! Me encanta tu insolencia.',
        'Nadie me supera usando magia astral en plena noche roja.',
        '¡Prepárate! Mis constelaciones violetas doblarán tu mejor rayo.',
      ],
      PlayableCharacter.sakuya: [
        'Incluso el tiempo parece curvarse en estos peldaños lunares, doncella.',
        'Mi reloj responde a mi voluntad, no a tus eclipses artificiales.',
        '¡Detén la marea cósmica si de verdad dominas las manecillas!',
      ],
      PlayableCharacter.homura: [
        'En el vacío nocturno, una sola chispa destaca demasiado, monje.',
        'Arderé más fuerte mientras más oscuro se vuelva tu cielo.',
        '¡Ven entonces! Que mi vórtice pruebe el temple de tu llama.',
      ],
      PlayableCharacter.suiren: [
        'Aquí no hay viento ni bambú que te guíe, espíritu de jade.',
        'Mi danza no necesita suelo firme cuando el corazón está sereno.',
        '¡Veamos si tu agilidad sobrevive a las espirales del eclipse!',
      ],
      PlayableCharacter.yomi: [
        'Hermana del eclipse... tu aura oscura resuena igual que el sexto altar.',
        'No vine a adorar la sombra, Tsukuyomi; vine a impedir la fractura final.',
        '¡Entonces enfrenta la verdadera gravedad del vacío sin pestañear!',
      ],
    },

    // Acto VI — HYPERGRID-Ω (Soberana de la Retícula)
    6: {
      PlayableCharacter.rei: [
        'Por fin subes al Altar de la Luna Carmesí, Rei. La retícula entera aguarda tu juicio.',
        'Este templo nació para proteger el mundo, no para encerrarlo en balas infinitas.',
        '¡Despliega tus ofudas finales! ¡La última apoteosis de Hypergrid comienza ahora!',
      ],
      PlayableCharacter.kuroha: [
        'La bruja más temeraria llega hasta mi trono bajo la luna llena carmesí.',
        'Todo este santuario fue un gran espectáculo. ¡Hora del gran final!',
        '¡Muéstrame si tu chispa estelar puede quebrar la matriz suprema!',
      ],
      PlayableCharacter.sakuya: [
        'Ni un rasguño en tu vestido plateado al cruzar cinco guardianas. Impresionante.',
        'El último grano de arena ya cayó. Esta anomalía termina en este instante.',
        '¡Detén el mundo entero si puedes contra la Soberana de la Retícula!',
      ],
      PlayableCharacter.homura: [
        'Tu fuego sagrado ilumina el altar entero. ¿Crees poder purificar la Luna Roja?',
        'No descansaré hasta que la retícula vuelva a ser un santuario de paz.',
        '¡Arde con todo tu espíritu ante la Matriz Escarlata eterna!',
      ],
      PlayableCharacter.suiren: [
        'Un espíritu tan libre llegando al corazón mismo de la retícula geométrica...',
        'El viento siempre encuentra salida incluso en la jaula más perfecta.',
        '¡Danza por última vez entre los círculos dorados de mi apoteosis!',
      ],
      PlayableCharacter.yomi: [
        'Sabías desde el primer paso que todo convergía en este eclipse, Yomi.',
        'Cada estrella alineada me trajo hasta ti para sellar la retícula para siempre.',
        '¡Que el choque entre tu eclipse y mi matriz decida el destino del templo!',
      ],
    },
  };
}
