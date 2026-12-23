import 'package:civiclens/app/app.dart';
import 'package:civiclens/app/di/injection.dart';
import 'package:civiclens/core/services/supabase_service.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();
  await sl<SupabaseService>().initialize();
  runApp(const CivicLensApp());
}
