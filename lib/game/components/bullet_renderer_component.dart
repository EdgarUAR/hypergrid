import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flame/components.dart';

import '../../domain/engine/bullet_pool.dart';
import '../../domain/models/stage_models.dart';

/// Renderizado GPU en lote mediante `canvas.drawRawAtlas` (corrige BUG-02, ampliado MNT-07).
///
/// Pre-hornea una sola vez 8 geometrías estilo Touhou (6 formas enemigas + ofuda dorado + cristal celeste)
/// en un atlas `ui.Image` offscreen de 512×128 (fila 0 = halo tintable, fila 1 = núcleo blanco).
/// Dibuja todos los proyectiles activos en solo 2 llamadas GPU por cuadro a 60 FPS.
class BulletRendererComponent extends Component {
  BulletRendererComponent({
    required this.playerBullets,
    required this.enemyBullets,
  })  : _maxTotal = playerBullets.capacity + enemyBullets.capacity,
        _outerTransforms = Float32List(
          (playerBullets.capacity + enemyBullets.capacity) * 4,
        ),
        _outerRects = Float32List(
          (playerBullets.capacity + enemyBullets.capacity) * 4,
        ),
        _outerColors = Int32List(
          playerBullets.capacity + enemyBullets.capacity,
        ),
        _coreTransforms = Float32List(
          (playerBullets.capacity + enemyBullets.capacity) * 4,
        ),
        _coreRects = Float32List(
          (playerBullets.capacity + enemyBullets.capacity) * 4,
        );

  static const double _tileSize = 64.0;
  static const double _halfTile = _tileSize * 0.5;
  static const int _playerOfudaCol = 6;
  static const int _playerCrystalCol = 7;

  final BulletPool playerBullets;
  final BulletPool enemyBullets;
  final int _maxTotal;

  final Float32List _outerTransforms;
  final Float32List _outerRects;
  final Int32List _outerColors;
  final Float32List _coreTransforms;
  final Float32List _coreRects;

  final ui.Paint _atlasPaint = ui.Paint()..filterQuality = ui.FilterQuality.low;
  ui.Image? _atlas;

  bool get hasAtlas => _atlas != null;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _atlas = await _bakeBulletAtlas();
  }

  @override
  void onRemove() {
    _atlas?.dispose();
    _atlas = null;
    super.onRemove();
  }

  @override
  void render(ui.Canvas canvas) {
    final atlas = _atlas;
    if (atlas == null) return;

    int outerCount = 0;
    int coreCount = 0;

    // 1) Proyectiles del jugador (ofudas dorados y cristales celestes semitransparentes)
    if (playerBullets.activeCount > 0) {
      final pSlots = playerBullets.slots;
      const scale = 15.0 / 34.0;

      for (int i = 0; i < playerBullets.capacity; i++) {
        final b = pSlots[i];
        if (!b.active) continue;
        if (outerCount >= _maxTotal) break;

        final isCrystal = b.shape == BulletShape.diamond;
        final col = isCrystal ? _playerCrystalCol : _playerOfudaCol;
        final srcL = col * _tileSize;
        final srcR = srcL + _tileSize;
        final tint = isCrystal ? 0xAA7DD3FC : 0xAAFFD584;

        final tx = b.x - _halfTile * scale;
        final ty = b.y - _halfTile * scale;

        final o4 = outerCount * 4;
        _outerTransforms[o4] = scale;
        _outerTransforms[o4 + 1] = 0.0;
        _outerTransforms[o4 + 2] = tx;
        _outerTransforms[o4 + 3] = ty;
        _outerRects[o4] = srcL;
        _outerRects[o4 + 1] = 0.0;
        _outerRects[o4 + 2] = srcR;
        _outerRects[o4 + 3] = _tileSize;
        _outerColors[outerCount] = tint;
        outerCount++;

        final c4 = coreCount * 4;
        _coreTransforms[c4] = scale;
        _coreTransforms[c4 + 1] = 0.0;
        _coreTransforms[c4 + 2] = tx;
        _coreTransforms[c4 + 3] = ty;
        _coreRects[c4] = srcL;
        _coreRects[c4 + 1] = _tileSize;
        _coreRects[c4 + 2] = srcR;
        _coreRects[c4 + 3] = _tileSize * 2;
        coreCount++;
      }
    }

    // 2) Proyectiles enemigos (núcleo blanco + doble halo Touhou tintado)
    if (enemyBullets.activeCount > 0) {
      final eSlots = enemyBullets.slots;

      for (int i = 0; i < enemyBullets.capacity; i++) {
        final b = eSlots[i];
        if (!b.active) continue;
        if (outerCount >= _maxTotal) break;

        final col = b.shape.index;
        final srcL = col * _tileSize;
        final srcR = srcL + _tileSize;

        final scale = b.radius / 16.0;
        double scos = scale;
        double ssin = 0.0;

        if (b.shape == BulletShape.needle ||
            b.shape == BulletShape.shard ||
            b.shape == BulletShape.beamPulse) {
          final speedSq = b.vx * b.vx + b.vy * b.vy;
          if (speedSq > 0.0001) {
            final inv = scale / math.sqrt(speedSq);
            scos = b.vx * inv;
            ssin = b.vy * inv;
          }
        }

        final tx = b.x - _halfTile * scos + _halfTile * ssin;
        final ty = b.y - _halfTile * ssin - _halfTile * scos;

        final o4 = outerCount * 4;
        _outerTransforms[o4] = scos;
        _outerTransforms[o4 + 1] = ssin;
        _outerTransforms[o4 + 2] = tx;
        _outerTransforms[o4 + 3] = ty;
        _outerRects[o4] = srcL;
        _outerRects[o4 + 1] = 0.0;
        _outerRects[o4 + 2] = srcR;
        _outerRects[o4 + 3] = _tileSize;
        _outerColors[outerCount] = b.colorArgb;
        outerCount++;

        final c4 = coreCount * 4;
        _coreTransforms[c4] = scos;
        _coreTransforms[c4 + 1] = ssin;
        _coreTransforms[c4 + 2] = tx;
        _coreTransforms[c4 + 3] = ty;
        _coreRects[c4] = srcL;
        _coreRects[c4 + 1] = _tileSize;
        _coreRects[c4 + 2] = srcR;
        _coreRects[c4 + 3] = _tileSize * 2;
        coreCount++;
      }
    }

    if (outerCount == 0) return;

    canvas.drawRawAtlas(
      atlas,
      Float32List.sublistView(_outerTransforms, 0, outerCount * 4),
      Float32List.sublistView(_outerRects, 0, outerCount * 4),
      Int32List.sublistView(_outerColors, 0, outerCount),
      ui.BlendMode.modulate,
      null,
      _atlasPaint,
    );

    canvas.drawRawAtlas(
      atlas,
      Float32List.sublistView(_coreTransforms, 0, coreCount * 4),
      Float32List.sublistView(_coreRects, 0, coreCount * 4),
      null,
      ui.BlendMode.srcOver,
      null,
      _atlasPaint,
    );
  }

  static Future<ui.Image> _bakeBulletAtlas() {
    const cols = 8;
    const width = cols * 64;
    const height = 128;

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(
      recorder,
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    );

    final glowPaint = ui.Paint()
      ..color = const ui.Color(0x88FFFFFF)
      ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 6.0);
    final glowStrokePaint = ui.Paint()
      ..color = const ui.Color(0x77FFFFFF)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 9.0
      ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 5.0);
    final solidPaint = ui.Paint()
      ..color = const ui.Color(0xFFFFFFFF)
      ..style = ui.PaintingStyle.fill;
    final corePaint = ui.Paint()
      ..color = const ui.Color(0xFFFFFFFF)
      ..style = ui.PaintingStyle.fill;
    final strokePaint = ui.Paint()
      ..color = const ui.Color(0xFFFFFFFF)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 6.5;
    final coreStrokePaint = ui.Paint()
      ..color = const ui.Color(0xFFFFFFFF)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 2.8;

    ui.Offset centerOf(int col, int row) =>
        ui.Offset(col * _tileSize + _halfTile, row * _tileSize + _halfTile);

    // Col 0: ORB (esfera luminosa Touhou con doble halo)
    final orbOut = centerOf(BulletShape.orb.index, 0);
    canvas.drawCircle(orbOut, 22, glowPaint);
    canvas.drawCircle(orbOut, 16.5, solidPaint);
    canvas.drawCircle(centerOf(BulletShape.orb.index, 1), 10.2, corePaint);

    // Col 1: NEEDLE (kunai / aguja orientada a +X)
    final needleOut = centerOf(BulletShape.needle.index, 0);
    final needlePath = ui.Path()
      ..moveTo(needleOut.dx + 26, needleOut.dy)
      ..lineTo(needleOut.dx, needleOut.dy + 9.5)
      ..lineTo(needleOut.dx - 20, needleOut.dy)
      ..lineTo(needleOut.dx, needleOut.dy - 9.5)
      ..close();
    canvas.drawPath(needlePath, glowPaint);
    canvas.drawPath(needlePath, solidPaint);
    final needleCore = centerOf(BulletShape.needle.index, 1);
    canvas.drawOval(
      ui.Rect.fromCenter(center: needleCore, width: 22, height: 7.5),
      corePaint,
    );

    // Col 2: DIAMOND (cristal facetado Touhou)
    final diaOut = centerOf(BulletShape.diamond.index, 0);
    final diaPath = ui.Path()
      ..moveTo(diaOut.dx, diaOut.dy - 22)
      ..lineTo(diaOut.dx + 15.5, diaOut.dy)
      ..lineTo(diaOut.dx, diaOut.dy + 22)
      ..lineTo(diaOut.dx - 15.5, diaOut.dy)
      ..close();
    canvas.drawPath(diaPath, glowPaint);
    canvas.drawPath(diaPath, solidPaint);
    final diaCore = centerOf(BulletShape.diamond.index, 1);
    final diaCorePath = ui.Path()
      ..moveTo(diaCore.dx, diaCore.dy - 12.0)
      ..lineTo(diaCore.dx + 8.5, diaCore.dy)
      ..lineTo(diaCore.dx, diaCore.dy + 12.0)
      ..lineTo(diaCore.dx - 8.5, diaCore.dy)
      ..close();
    canvas.drawPath(diaCorePath, corePaint);

    // Col 3: RING (aro sagrado luminoso)
    final ringOut = centerOf(BulletShape.ring.index, 0);
    canvas.drawCircle(ringOut, 16, glowStrokePaint);
    canvas.drawCircle(ringOut, 15.5, strokePaint);
    canvas.drawCircle(centerOf(BulletShape.ring.index, 1), 15.5, coreStrokePaint);

    // Col 4: SHARD (estrella Touhou luminosa de 5 puntas)
    final shardOut = centerOf(BulletShape.shard.index, 0);
    final shardPath = ui.Path();
    for (int i = 0; i < 10; i++) {
      final a = (math.pi * i) / 5.0;
      final r = i.isEven ? 22.0 : 10.0;
      final px = shardOut.dx + math.cos(a) * r;
      final py = shardOut.dy + math.sin(a) * r;
      if (i == 0) {
        shardPath.moveTo(px, py);
      } else {
        shardPath.lineTo(px, py);
      }
    }
    shardPath.close();
    canvas.drawPath(shardPath, glowPaint);
    canvas.drawPath(shardPath, solidPaint);
    final shardCore = centerOf(BulletShape.shard.index, 1);
    final shardCorePath = ui.Path();
    for (int i = 0; i < 10; i++) {
      final a = (math.pi * i) / 5.0;
      final r = i.isEven ? 11.5 : 5.2;
      final px = shardCore.dx + math.cos(a) * r;
      final py = shardCore.dy + math.sin(a) * r;
      if (i == 0) {
        shardCorePath.moveTo(px, py);
      } else {
        shardCorePath.lineTo(px, py);
      }
    }
    shardCorePath.close();
    canvas.drawPath(shardCorePath, corePaint);

    // Col 5: BEAM PULSE (orientado a +X)
    final beamOut = centerOf(BulletShape.beamPulse.index, 0);
    final beamRRect = ui.RRect.fromRectAndRadius(
      ui.Rect.fromCenter(center: beamOut, width: 48, height: 18),
      const ui.Radius.circular(9),
    );
    canvas.drawRRect(beamRRect, glowPaint);
    canvas.drawRRect(beamRRect, solidPaint);
    final beamCore = centerOf(BulletShape.beamPulse.index, 1);
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromCenter(center: beamCore, width: 38, height: 8.5),
        const ui.Radius.circular(4.2),
      ),
      corePaint,
    );

    // Col 6: PLAYER OFUDA (talismán dorado hacia arriba)
    final pOut = centerOf(_playerOfudaCol, 0);
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromCenter(center: pOut, width: 15, height: 42),
        const ui.Radius.circular(3.5),
      ),
      solidPaint,
    );
    final pCore = centerOf(_playerOfudaCol, 1);
    canvas.drawRRect(
      ui.RRect.fromRectAndRadius(
        ui.Rect.fromCenter(center: pCore, width: 7, height: 30),
        const ui.Radius.circular(2),
      ),
      ui.Paint()..color = const ui.Color(0xAAFFFFFF),
    );

    // Col 7: PLAYER CRYSTAL (cristal celeste vertical)
    final cOut = centerOf(_playerCrystalCol, 0);
    final cPath = ui.Path()
      ..moveTo(cOut.dx, cOut.dy - 22)
      ..lineTo(cOut.dx + 9.5, cOut.dy)
      ..lineTo(cOut.dx, cOut.dy + 20)
      ..lineTo(cOut.dx - 9.5, cOut.dy)
      ..close();
    canvas.drawPath(cPath, solidPaint);
    final cCore = centerOf(_playerCrystalCol, 1);
    final cCorePath = ui.Path()
      ..moveTo(cCore.dx, cCore.dy - 14)
      ..lineTo(cCore.dx + 4.8, cCore.dy)
      ..lineTo(cCore.dx, cCore.dy + 12)
      ..lineTo(cCore.dx - 4.8, cCore.dy)
      ..close();
    canvas.drawPath(cCorePath, ui.Paint()..color = const ui.Color(0xBBFFFFFF));

    final picture = recorder.endRecording();
    final imageFuture = picture.toImage(width, height);
    picture.dispose();
    return imageFuture;
  }
}
