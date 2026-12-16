import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/services/firebase_push_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebasePushService.initialize();
  runApp(const XevronaApp());
}
