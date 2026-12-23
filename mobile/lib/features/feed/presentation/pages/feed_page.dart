import 'package:civiclens/core/utils/l10n_extensions.dart';
import 'package:civiclens/core/widgets/app_placeholder_view.dart';
import 'package:material_ui/material_ui.dart';

class FeedPage extends StatelessWidget {
  const FeedPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.feedTitle)),
      body: AppPlaceholderView(
        icon: Icons.dynamic_feed_outlined,
        title: l10n.feedPlaceholderTitle,
        description: l10n.feedPlaceholderDescription,
      ),
    );
  }
}
