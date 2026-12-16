import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';

import '../../domain/engine/arena_constants.dart';
import '../../domain/models/playable_character.dart';

/// Renderizador de efectos visuales distintivos para la bomba única de cada personaje (MNT-15).
class BombEffectComponent extends Component {
  PlayableCharacter _character = PlayableCharacter.rei;
  double _duration = 1.5;
  double _remaining = 0.0;
  double _originX = ArenaConstants.playerStartX;
  double _originY = ArenaConstants.playerStartY;

  final ui.Paint _fillPaint = ui.Paint()..style = ui.PaintingStyle.fill;
  final ui.Paint _strokePaint = ui.Paint()..style = ui.PaintingStyle.stroke;

  bool get isActive => _remaining > 0.0;

  void trigger({
    required PlayableCharacter character,
    required double durationSec,
    required double originX,
    required double originY,
  }) {
    _character = character;
    _duration = durationSec > 0 ? durationSec : 1.5;
    _remaining = _duration;
    _originX = originX;
    _originY = originY;
  }

  void updateOrigin(double x, double y) {
    _originX = x;
    _originY = y;
  }

  void clear() {
    _remaining = 0.0;
  }

  @override
  void update(double dt) {
    if (_remaining > 0.0) {
      _remaining = math.max(0.0, _remaining - dt);
    }
  }

  @override
  void render(ui.Canvas canvas) {
    if (_remaining <= 0.0) return;

    final p = (1.0 - _remaining / _duration).clamp(0.0, 1.0);
    final fade = (1.0 - p * 0.85).clamp(0.0, 1.0);
    final primary = ui.Color(_character.primaryColorArgb);
    final secondary = ui.Color(_character.secondaryColorArgb);

    switch (_character) {
      case PlayableCharacter.rei:
        // Sello Fantasma: 6 orbes carmesí-dorados girando y expandiéndose
        final r = 24.0 + p * 230.0;
        for (int i = 0; i < 6; i++) {
          final ang = p * 7.5 + (math.pi * 2 * i) / 6;
          final ox = _originX + math.cos(ang) * r;
          final oy = _originY + math.sin(ang) * r;
          _fillPaint.color =
              const ui.Color(0xFFFF2A55).withValues(alpha: 0.42 * fade);
          canvas.drawCircle(ui.Offset(ox, oy), 24.0, _fillPaint);
          _fillPaint.color = primary.withValues(alpha: 0.88 * fade);
          canvas.drawCircle(ui.Offset(ox, oy), 12.0, _fillPaint);
        }
        _strokePaint
          ..color = primary.withValues(alpha: 0.55 * fade)
          ..strokeWidth = 2.6;
        canvas.drawCircle(ui.Offset(_originX, _originY), r, _strokePaint);

      case PlayableCharacter.kuroha:
        // Chispa Maestra: haz vertical masivo dorado-violeta desde Kuroha hacia arriba
        final pulse = math.sin(p * math.pi).clamp(0.2, 1.0);
        final beamW = 72.0 * pulse + 16.0;
        _fillPaint.color = secondary.withValues(alpha: 0.36 * fade);
        canvas.drawRect(
          ui.Rect.fromLTWH(_originX - beamW * 0.72, 0, beamW * 1.44, _originY),
          _fillPaint,
        );
        _fillPaint.color = primary.withValues(alpha: 0.65 * fade);
        canvas.drawRect(
          ui.Rect.fromLTWH(_originX - beamW * 0.44, 0, beamW * 0.88, _originY),
          _fillPaint,
        );
        _fillPaint.color = const ui.Color(0xFFFFFFFF).withValues(alpha: 0.85 * fade);
        canvas.drawRect(
          ui.Rect.fromLTWH(_originX - beamW * 0.16, 0, beamW * 0.32, _originY),
          _fillPaint,
        );

      case PlayableCharacter.sakuya:
        // Reloj Lunar: gran esfera horaria celeste-plata y manecillas girando
        const cx = ArenaConstants.width * 0.5;
        const cy = ArenaConstants.height * 0.45;
        final clockR = 45.0 + p * 185.0;
        _strokePaint
          ..color = primary.withValues(alpha: 0.70 * fade)
          ..strokeWidth = 2.8;
        canvas.drawCircle(ui.Offset(cx, cy), clockR, _strokePaint);
        canvas.drawCircle(ui.Offset(cx, cy), clockR * 0.76, _strokePaint);
        final handA = -math.pi / 2 + p * math.pi * 6.0;
        final handB = -math.pi / 2 - p * math.pi * 2.5;
        _strokePaint.color = secondary.withValues(alpha: 0.90 * fade);
        canvas.drawLine(
          const ui.Offset(cx, cy),
          ui.Offset(cx + math.cos(handA) * clockR * 0.88, cy + math.sin(handA) * clockR * 0.88),
          _strokePaint,
        );
        canvas.drawLine(
          const ui.Offset(cx, cy),
          ui.Offset(cx + math.cos(handB) * clockR * 0.58, cy + math.sin(handB) * clockR * 0.58),
          _strokePaint,
        );

      case PlayableCharacter.homura:
        // Pilar del Fénix: 3 columnas ígneas expansivas recorriendo la arena
        for (final px in const [90.0, 180.0, 270.0]) {
          final colW = 36.0 + math.sin(p * math.pi) * 44.0;
          _fillPaint.color = primary.withValues(alpha: 0.38 * fade);
          canvas.drawRect(
            ui.Rect.fromLTWH(px - colW * 0.5, 0, colW, ArenaConstants.height),
            _fillPaint,
          );
          _fillPaint.color = secondary.withValues(alpha: 0.62 * fade);
          canvas.drawRect(
            ui.Rect.fromLTWH(px - colW * 0.22, 0, colW * 0.44, ArenaConstants.height),
            _fillPaint,
          );
        }

      case PlayableCharacter.suiren:
        // Tormenta de Bambú: vórtice esmeralda giratorio protector alrededor del jugador
        for (int ring = 0; ring < 3; ring++) {
          final r = 42.0 + ring * 48.0 + p * 85.0;
          _strokePaint
            ..color = (ring.isEven ? primary : secondary)
                .withValues(alpha: 0.72 * fade)
            ..strokeWidth = 3.0;
          canvas.drawCircle(ui.Offset(_originX, _originY), r, _strokePaint);
          for (int j = 0; j < 8; j++) {
            final ang = p * (5.5 + ring * 2.0) + (math.pi * 2 * j) / 8;
            final lx = _originX + math.cos(ang) * r;
            final ly = _originY + math.sin(ang) * r;
            _fillPaint.color = secondary.withValues(alpha: 0.85 * fade);
            canvas.drawCircle(ui.Offset(lx, ly), 5.5, _fillPaint);
          }
        }

      case PlayableCharacter.yomi:
        // Eclipse Total: singularidad oscura en el centro con anillos de absorción
        const ex = ArenaConstants.width * 0.5;
        const ey = ArenaConstants.height * 0.42;
        final orbR = p < 0.78 ? (58.0 - p * 30.0) : ((p - 0.78) / 0.22) * 260.0;
        _fillPaint.color = const ui.Color(0xCC0A0216).withValues(alpha: fade);
        canvas.drawCircle(const ui.Offset(ex, ey), orbR.clamp(16.0, 260.0), _fillPaint);
        _strokePaint
          ..color = primary.withValues(alpha: 0.85 * fade)
          ..strokeWidth = 3.2;
        canvas.drawCircle(const ui.Offset(ex, ey), orbR.clamp(16.0, 260.0), _strokePaint);
        _strokePaint
          ..color = secondary.withValues(alpha: 0.65 * fade)
          ..strokeWidth = 1.8;
        canvas.drawCircle(
          const ui.Offset(ex, ey),
          (220.0 * (1.0 - p)).clamp(12.0, 220.0),
          _strokePaint,
        );
    }
  }
}
