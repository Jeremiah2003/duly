import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'services/notification_service.dart';
import 'services/task_storage.dart';
import 'state/task_controller.dart';
import 'theme/duly_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = TaskController(
    storage: TaskStorage(),
    notifications: LocalNotificationService(),
  );
  runApp(DulyApp(controller: controller, autoInit: true));
}

class DulyApp extends StatefulWidget {
  const DulyApp({
    super.key,
    required this.controller,
    this.autoInit = false,
  });

  final TaskController controller;
  final bool autoInit;

  @override
  State<DulyApp> createState() => _DulyAppState();
}

class _DulyAppState extends State<DulyApp> {
  @override
  void initState() {
    super.initState();
    if (widget.autoInit) {
      widget.controller.init();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'Duly',
          debugShowCheckedModeBanner: false,
          theme: DulyTheme.light(),
          darkTheme: DulyTheme.dark(),
          themeMode: widget.controller.themeMode,
          home: HomeScreen(controller: widget.controller),
        );
      },
    );
  }
}
