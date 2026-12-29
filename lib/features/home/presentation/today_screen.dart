import 'package:material_ui/material_ui.dart';

import '../../dashboard/presentation/screens/dashboard_screen.dart';

/// Primary Today tab delegating directly to the live Module 8 [DashboardScreen].
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const DashboardScreen();
  }
}
