import 'package:material_ui/material_ui.dart';

import '../../../app/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// Module 1 shell for the Decks library screen.
///
/// Full CRUD, search, deck colors/icons, and due counts arrive in Module 5.
class DecksScreen extends StatelessWidget {
  const DecksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Decks')),
      body: const SafeArea(
        top: false,
        child: EmptyStateView(
          icon: Icons.style_outlined,
          title: 'Your decks will live here',
          message:
              'Deck creation, search, custom accents, and local SQLite storage '
              'will be added in the next modules.',
          accentColor: AppColors.teal,
        ),
      ),
    );
  }
}
