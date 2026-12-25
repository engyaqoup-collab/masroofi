import 'package:material_ui/material_ui.dart';
import '../widgets/common_widgets.dart';
import 'home_screen.dart';
import 'quick_add_sheet.dart';
import 'reports_screen.dart';
import 'savings_screen.dart';
import 'work_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tabIndex = 0;
  int _workSubTab = 0;

  void _openWorkTab(int subTab) {
    setState(() {
      _tabIndex = 3;
      _workSubTab = subTab;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        onNavigateTab: (i) => setState(() => _tabIndex = i),
        onOpenVoiceNotes: () => _openWorkTab(2),
        onOpenAlarmSettings: () => _openWorkTab(1),
      ),
      const ReportsScreen(),
      const SavingsScreen(),
      WorkScreen(initialSubTab: _workSubTab),
    ];

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _tabIndex,
        children: pages,
      ),
      bottomNavigationBar: FloatingNavBar(
        currentIndex: _tabIndex,
        onSelectTab: (i) => setState(() => _tabIndex = i),
        onAddPressed: () => QuickAddSheet.show(
          context,
          onOpenVoiceNotes: () => _openWorkTab(2),
          onOpenWorkSchedule: () => _openWorkTab(0),
        ),
      ),
    );
  }
}
