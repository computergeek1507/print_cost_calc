import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'services/settings_store.dart';
import 'ui/home_page.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = SettingsStore();
  await store.load();
  // Optional: open a model file passed on the command line (file association
  // / "open with"). First arg that looks like a model path wins.
  final initialFile = args.where(_looksLikeModel).cast<String?>().firstWhere(
        (_) => true,
        orElse: () => null,
      );
  runApp(PrintCostApp(store: store, initialFilePath: initialFile));
}

bool _looksLikeModel(String path) {
  final p = path.toLowerCase();
  return p.endsWith('.stl') ||
      p.endsWith('.gcode') ||
      p.endsWith('.gco') ||
      p.endsWith('.g');
}

class PrintCostApp extends StatelessWidget {
  final SettingsStore store;
  final String? initialFilePath;
  const PrintCostApp({super.key, required this.store, this.initialFilePath});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: store,
      child: MaterialApp(
        title: 'Print Cost Calculator',
        theme: ThemeData(
          colorSchemeSeed: Colors.indigo,
          useMaterial3: true,
          brightness: Brightness.light,
        ),
        darkTheme: ThemeData(
          colorSchemeSeed: Colors.indigo,
          useMaterial3: true,
          brightness: Brightness.dark,
        ),
        home: HomePage(initialFilePath: initialFilePath),
      ),
    );
  }
}
