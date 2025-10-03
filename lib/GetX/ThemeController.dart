import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ThemeData.dart';

class ThemeController extends GetxController {
  RxBool isDarkMode = true.obs;

  @override
  void onInit() {
    super.onInit();
    loadTheme(); // Load saved theme when the app starts
  }

  void toggleTheme() async {
    isDarkMode.value = !isDarkMode.value;
    Get.changeTheme(isDarkMode.value ? darkTheme : lightTheme);

    // Save theme preference
    SharedPreferences prefs = await SharedPreferences.getInstance();
    prefs.setBool('isDarkMode', isDarkMode.value);
  }

  void loadTheme() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    isDarkMode.value = prefs.getBool('isDarkMode') ?? true;
    Get.changeTheme(isDarkMode.value ? darkTheme : lightTheme);
  }
}
