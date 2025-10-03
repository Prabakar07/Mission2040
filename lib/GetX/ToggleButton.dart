import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../GetX/ThemeController.dart';

class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeController themeController = Get.find();

    return IconButton(
      icon: Obx(() => Icon(themeController.isDarkMode.value ? Icons.light_mode : Icons.dark_mode)),
      color: Theme.of(context).primaryColor,
      onPressed: () {
        themeController.toggleTheme();
      },
    );
  }
}
