import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:learnue4/app.dart';
import 'package:learnue4/controller/main_bottom_navbar_controller.dart';
import 'package:learnue4/screen/dashboard.dart';
import 'package:learnue4/screen/project_files_review_screen.dart';
import 'package:learnue4/utils/app_colors.dart';

class MainBottomNavbar extends StatefulWidget {
  const MainBottomNavbar({super.key});

  @override
  State<MainBottomNavbar> createState() => _MainBottomNavbarState();
}

class _MainBottomNavbarState extends State<MainBottomNavbar> {

  final MainBottomNavbarController _navbarController =
  Get.put(MainBottomNavbarController());

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  late final List<Widget> _screens = [
    const HomePage(),
    const ProjectFilesReview(),
    const Dashboard(),
  ];


  void _onItemTapped(int index) {
    if (index == 3) {
      _scaffoldKey.currentState?.openEndDrawer();
    } else {
      _navbarController.changeIndex(index);
    }
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      key: _scaffoldKey,
      body: GetBuilder<MainBottomNavbarController>(builder: (controller) {
        return _screens[controller.selectedIndex];
      }),
      bottomNavigationBar:
      GetBuilder<MainBottomNavbarController>(builder: (controller) {
        return BottomNavigationBar(
          currentIndex: controller.selectedIndex,
          onTap: _onItemTapped,
          selectedItemColor: AppColors.primaryColor,
          unselectedItemColor: Colors.grey,
          showUnselectedLabels: true,
          items: const [
            BottomNavigationBarItem(
                icon: Icon(Icons.home_filled), label: 'Home'),
            // BottomNavigationBarItem(
            //     icon: Icon(Icons.message), label: 'Messages'),
            BottomNavigationBarItem(
                icon: Icon(Icons.folder), label: 'Project Files'),
            BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: 'Dashboard'),
            // BottomNavigationBarItem(icon: Icon(Icons.menu), label: 'More'),
          ],
        );
      }),
    );
  }
}
