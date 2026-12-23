import 'package:civiclens/app/app.dart';
import 'package:civiclens/app/di/injection.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();
  runApp(const CivicLensApp());
}
