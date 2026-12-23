import 'package:civiclens/core/utils/l10n_extensions.dart';
import 'package:civiclens/core/widgets/app_placeholder_view.dart';
import 'package:material_ui/material_ui.dart';

class ReportIssuePage extends StatelessWidget {
  const ReportIssuePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.reportTitle)),
      body: AppPlaceholderView(
        icon: Icons.add_a_photo_outlined,
        title: l10n.reportPlaceholderTitle,
        description: l10n.reportPlaceholderDescription,
      ),
    );
  }
}
