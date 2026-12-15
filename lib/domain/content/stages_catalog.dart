import '../models/stage_models.dart';
import 'stage_1.dart';
import 'stage_2.dart';
import 'stage_3.dart';
import 'stage_4.dart';
import 'stage_5.dart';
import 'stage_6.dart';

/// Catálogo oficial de los 6 escenarios y 6 jefes × 6 fases de Hypergrid.
class StagesCatalog {
  const StagesCatalog._();

  static const List<StageDef> stages = [
    stage1Def,
    stage2Def,
    stage3Def,
    stage4Def,
    stage5Def,
    stage6Def,
  ];

  static StageDef byNumber(int stageNumber) {
    final idx = (stageNumber - 1).clamp(0, stages.length - 1);
    return stages[idx];
  }
}
