import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'providers/budget_state.dart';
import 'screens/home_shell.dart';

void main() {
  runApp(const BudgetPlannerApp());
}

class BudgetPlannerApp extends StatelessWidget {
  const BudgetPlannerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => BudgetState()..initialize(),
      child: MaterialApp(
        title: 'Budget Planner',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF0F766E),
            brightness: Brightness.light,
          ),
          scaffoldBackgroundColor: const Color(0xFFF7FAF9),
          useMaterial3: true,
        ),
        home: const HomeShell(),
      ),
    );
  }
}
