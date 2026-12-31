import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../account/account_screen.dart';
import '../calendar/calendar_screen.dart';
import '../dashboard/admin_dashboard_screen.dart';
import '../dashboard/parent_dashboard_screen.dart';
import '../dashboard/teacher_dashboard_screen.dart';
import '../groups/groups_screen.dart';
import '../students/students_screen.dart';

/// Main bottom-navigation shell tailored to the signed-in role.
/// Teacher & Admin share the serene 5-tab bar:
/// 1. الرئيسية 2. حلقاتي/الحلقات 3. الطلاب 4. التقويم 5. حسابي
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.currentUser;
    if (user == null) return const SizedBox.shrink();

    if (user.isParent) {
      return Scaffold(
        body: IndexedStack(
          index: _index.clamp(0, 1),
          children: const [
            ParentDashboardScreen(),
            AccountScreen(),
          ],
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _index.clamp(0, 1),
          onTap: (i) => setState(() => _index = i),
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'متابعة الأبناء'),
            BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'حسابي'),
          ],
        ),
      );
    }

    final pages = [
      user.isAdmin
          ? AdminDashboardScreen(onNavigateTab: (i) => setState(() => _index = i))
          : TeacherDashboardScreen(onNavigateTab: (i) => setState(() => _index = i)),
      const GroupsScreen(),
      const StudentsScreen(),
      const CalendarScreen(),
      const AccountScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        items: [
          const BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'الرئيسية'),
          BottomNavigationBarItem(
            icon: const Icon(Icons.groups_rounded),
            label: user.isAdmin ? 'الحلقات' : 'حلقاتي',
          ),
          const BottomNavigationBarItem(icon: Icon(Icons.school_rounded), label: 'الطلاب'),
          const BottomNavigationBarItem(icon: Icon(Icons.calendar_month_rounded), label: 'التقويم'),
          const BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'حسابي'),
        ],
      ),
    );
  }
}
