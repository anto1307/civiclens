import 'package:civiclens/app/router/app_router.dart';
import 'package:civiclens/core/utils/l10n_extensions.dart';
import 'package:civiclens/core/widgets/app_placeholder_view.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.profileTitle),
        actions: [
          IconButton(
            tooltip: l10n.settingsTitle,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(AppRoutes.settings),
          ),
        ],
      ),
      body: AppPlaceholderView(
        icon: Icons.person_outline,
        title: l10n.profilePlaceholderTitle,
        description: l10n.profilePlaceholderDescription,
        action: FilledButton.icon(
          onPressed: () => context.push(AppRoutes.settings),
          icon: const Icon(Icons.settings_outlined),
          label: Text(l10n.openSettings),
        ),
      ),
    );
  }
}
