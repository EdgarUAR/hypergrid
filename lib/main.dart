import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app/hypergrid_app.dart';
import 'services/audio_service.dart';
import 'services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // RNF-05 / D-01: bloqueo permanente en orientación vertical (portrait).
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final storageService = await StorageService.init();
  final audioService = AudioService();
  await audioService.init(storageService.data.settings);

  runApp(
    HypergridApp(
      storageService: storageService,
      audioService: audioService,
    ),
  );
}
