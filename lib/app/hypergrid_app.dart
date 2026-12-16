import 'package:material_ui/material_ui.dart';

import '../services/audio_service.dart';
import '../services/storage_service.dart';
import '../ui/screens/main_menu_screen.dart';
import 'theme.dart';

/// Aplicación raíz Flutter para Hypergrid con control global de ciclo de vida del audio (MNT-10).
class HypergridApp extends StatefulWidget {
  const HypergridApp({
    super.key,
    required this.storageService,
    required this.audioService,
  });

  final StorageService storageService;
  final AudioService audioService;

  @override
  State<HypergridApp> createState() => _HypergridAppState();
}

class _HypergridAppState extends State<HypergridApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        widget.audioService.setAppInBackground(true);
      case AppLifecycleState.resumed:
        widget.audioService.setAppInBackground(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hypergrid',
      debugShowCheckedModeBanner: false,
      theme: HypergridTheme.build(),
      home: MainMenuScreen(
        storageService: widget.storageService,
        audioService: widget.audioService,
      ),
    );
  }
}
