import 'package:material_ui/material_ui.dart';

import '../services/audio_service.dart';
import '../services/storage_service.dart';
import '../ui/screens/main_menu_screen.dart';
import 'theme.dart';

/// Aplicación raíz Flutter para Hypergrid.
class HypergridApp extends StatelessWidget {
  const HypergridApp({
    super.key,
    required this.storageService,
    required this.audioService,
  });

  final StorageService storageService;
  final AudioService audioService;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hypergrid',
      debugShowCheckedModeBanner: false,
      theme: HypergridTheme.build(),
      home: MainMenuScreen(
        storageService: storageService,
        audioService: audioService,
      ),
    );
  }
}
