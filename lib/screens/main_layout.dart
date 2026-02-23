import 'package:flutter/material.dart';
import 'form_page.dart';
import 'kanji_list_page.dart';
import 'kanji_story_page.dart';
import 'profile_page.dart';
import 'exams_page.dart';
import 'courses_list_page.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
class MainLayout extends StatefulWidget {
  const MainLayout({super.key});

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const FormPage(),
      const KanjiListPage(),
      const CoursesListPage(),
      const ExamsPage(),
      const KanjiStoryPage(),
      const ProfilePage(),
    ];
    return Scaffold(
      body: pages[_currentIndex], // <-- đổi trang ở đây
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.black,
        selectedItemColor: Colors.white,
        unselectedItemColor: Colors.white70,
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.add),
            label: 'Form',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.list),
            label: 'List',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.school),
            label: 'Courses',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.quiz),
            label: 'Exams',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.auto_stories),
            label: 'Story',
          ),
          BottomNavigationBarItem(
            icon: _buildProfileIcon(context),
            label: 'Menu',
          ),
        ],
      ),
    );
  }

  Widget _buildProfileIcon(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.user;
    final avatarUrl = user?.avatarUrl ?? '';
    if (!authProvider.isAuthenticated) {
      return const Icon(Icons.login);
    }
    if (avatarUrl.isNotEmpty) {
      return CircleAvatar(
        radius: 12,
        backgroundImage: NetworkImage(avatarUrl),
        backgroundColor: Colors.white,
      );
    }
    return const Icon(Icons.person);
  }
}
