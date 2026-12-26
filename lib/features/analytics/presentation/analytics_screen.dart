import 'package:material_ui/material_ui.dart';

import '../../../app/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// Module 1 shell for the Analytics & Progress screen.
///
/// FL Chart visualizations, retention curves, and forecasts arrive in Module 9.
class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Stats')),
      body: const SafeArea(
        top: false,
        child: EmptyStateView(
          icon: Icons.insights_outlined,
          title: 'Memory insights coming soon',
          message:
              'Review activity, retention curves, streaks, and workload '
              'forecasts powered by FL Chart will appear here.',
          accentColor: AppColors.amber,
        ),
      ),
    );
  }
}
