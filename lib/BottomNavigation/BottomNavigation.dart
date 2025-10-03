// import 'package:dietplanner/CustomizedChallenges/category/createcategorypage.dart';
// import 'package:dietplanner/Extras/MonitorProcess.dart';
// import 'package:dietplanner/Challenges/ChallengesList.dart';
// import 'package:dietplanner/GetX/GetXController.dart';
// import 'package:dietplanner/Profile/ProfilePage.dart';
// import 'package:dietplanner/Screens/homeScreen.dart';
// import 'package:flutter/material.dart';
// import 'package:font_awesome_flutter/font_awesome_flutter.dart';
// import 'package:get/get.dart';
// import 'package:get/get_core/src/get_main.dart';
// import 'package:hive/hive.dart';
// import '../Chat/Feeds.dart';
// import '../Feed/PostModel.dart';
// import '../GetX/PrePlanController.dart';
// import '../GetX/WaterIntake1.dart';
// import '../Olympics/AllGames.dart';
// import '../Profile/PostScreenDetail.dart';
// import '../Screens/LastSixDaysHistory.dart';
// import '../Services/Services.dart';
// import '../UI/AddChild.dart';
// import '../main.dart';
//
// class BottomNavigation extends StatefulWidget {
//   final int index;
//   final int tab;
//   final int age;
//   final String gender;
//   final String bmi;
//   final String childId;
//
//   const BottomNavigation({
//     super.key,
//     this.index = 0,
//     this.tab = 0,
//     required this.age,
//     required this.gender,
//     required this.bmi,
//     required this.childId,
//   });
//
//   @override
//   State<BottomNavigation> createState() => _BottomNavigationState();
// }
//
// class _BottomNavigationState extends State<BottomNavigation> {
//   final FoodController controller = Get.put(FoodController());
//   final GlobalKey<FeedsPageState> _feedsPageKey = GlobalKey<FeedsPageState>();
//   int _selectedIndex = 0;
//   bool isLoading = false;
//
//   @override
//   void initState() {
//     super.initState();
//     _selectedIndex = widget.index;
//     _fetchChildren();
//     _fetchYourSelf();
//     // _updatedeviceId();
//   }
//
//   final FoodController childController = Get.put(FoodController());
//   final PlanController controller1 = Get.put(PlanController());
//   final WaterIntakeController controller3 = Get.put(WaterIntakeController());
//   DateTime? _lastHomeTap;
//   static const int _doubleTapTimeout = 300;
//   List children = [];
//   List parent = [];
//   void _handleHomeButtonTap() {
//     final now = DateTime.now();
//     if (_lastHomeTap != null &&
//         now.difference(_lastHomeTap!) < Duration(milliseconds: _doubleTapTimeout)) {
//       if (_selectedIndex == 0) {
//         _triggerFeedsRefresh();
//       }
//     }
//     _lastHomeTap = now;
//   }
//   void _triggerFeedsRefresh() {
//     if (_feedsPageKey.currentState != null) {
//       _feedsPageKey.currentState!.refreshData();
//     }
//   }
//
//   Future<void> _fetchChildren() async {
//     String? PhoneNumber = Services.pref.getString("mobileno");
//
//     if (PhoneNumber == null || PhoneNumber.isEmpty) {
//       print("Error: parentId is null or empty");
//       return;
//     }
//
//     try {
//       List<Map<String, dynamic>> childrenData =
//       await Services.getChildren(PhoneNumber);
//
//       if (mounted) {
//         setState(() {
//           children = childrenData;
//         });
//       }
//     } catch (e) {
//       print("Error fetching children: $e");
//       Get.snackbar("Error", "Failed to load children data");
//     }
//   }
//
//   Future<void> _fetchYourSelf() async {
//     String? userId = Services.pref.getString("parentId");
//
//     if (userId == null || userId.isEmpty) {
//       print("Error: parentId is null or empty");
//       return;
//     }
//
//     try {
//       List<Map<String, dynamic>> parentData =
//       await Services.getYourself(userId);
//
//       if (mounted) {
//         setState(() {
//           parent = parentData;
//         });
//       }
//     } catch (e) {
//       print("Error fetching children: $e");
//       Get.snackbar("Error", "Failed to load children data");
//     }
//   }
//
//   // Future<void> _updatedeviceId() async {
//   //   await Services.updateDeviceId(widget.childId.toString());
//   // }
//   // final GlobalKey<FeedsPageState> _feedsPageKey = GlobalKey<FeedsPageState>();
//   // DateTime? _lastTapTime;
//
//   List<Widget> get _pages => [
//     FeedsPage(key: _feedsPageKey),
//     CalendarPage(),
//     ChallengeList(),
//
//     ChallengeCreationPage(),
//     // Allgames(),
//     dashboardPage(
//       age: widget.age,
//       gender: widget.gender,
//       bmi: widget.bmi,
//       childId: widget.childId,
//     ),
//     ProfilePage(
//       key: ValueKey(controller.childId.string),
//       initialTabIndex: 0,
//     ),
//   ];
//
//   void _showAccountSwitcher(BuildContext context) {
//     showModalBottomSheet(
//       context: context,
//       isScrollControlled: true,
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//       ),
//       backgroundColor: Theme.of(context).scaffoldBackgroundColor,
//       builder: (context) {
//         return Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             SizedBox(height: 10),
//             Container(
//               width: 40,
//               height: 4,
//               decoration: BoxDecoration(
//                 color: Colors.grey[400],
//                 borderRadius: BorderRadius.circular(10),
//               ),
//             ),
//             SizedBox(height: 10),
//             Text("Switch Account",
//                 style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
//             SizedBox(height: 10),
//             Divider(),
//             ...List.generate(children.length, (index) {
//               return ListTile(
//                 leading: CircleAvatar(
//                   backgroundImage: (children[index]['image'] != null &&
//                       children[index]['image']!.isNotEmpty)
//                       ? NetworkImage(children[index]['image']!)
//                       : AssetImage('assets/profile.png') as ImageProvider,
//                 ),
//                 title: Text(children[index]['name']!),
//                 trailing: children[index]['_id'] == childController.childId.value
//                     ? Icon(
//                   Icons.check_circle,
//                   color: Theme.of(context).primaryColor,
//                 )
//                     : Icon(
//                   Icons.radio_button_unchecked,
//                   color: Colors.grey,
//                 ),
//                 onTap: () async{
//                   setState(() {
//                     isLoading = true;
//                   });
//                   await Services.RemoveDeviceID(childController.childId.toString() ?? "");
//                   String gender =
//                   children[index]["gender"] == "Female" ? "Girls" : "Boys";
//
//                   childController.clearChild();
//                   childController.clearMyFoods();
//
//                   controller1.clearChild();
//                   controller1.clearMyFoods();
//                   controller3.clearWaterData();
//                   await PostDetailScreen.clearCache();
//                   final postBox = Hive.box<Post1>('postsBox');
//                   await postBox.clear();
//                   FeedsPage.clearCache();
//
//                   childController.updateChild(
//                     newChildId: children[index]["_id"],
//                     newName: children[index]["name"],
//                     newAge:
//                     int.tryParse(children[index]["age"].toString()) ?? 0,
//                     newGender: children[index]["gender"],
//                     newHeight: children[index]["height"].toString(),
//                     newWeight: children[index]["weight"].toString(),
//                     newBmi: children[index]["bmi"].toString(),
//                     newImage: children[index]["image"] ?? "",
//                     newWaterTarget:
//                     int.tryParse(children[index]["waterInTakeTarget"].toString()) ?? 0,
//                     isWaterIntakeTarget: children[index]["isWaterIntakeTarget"] ?? false,
//                     isProteinTarget: children[index]["isProteinTarget"] ?? false,
//                   );
//
//                   controller1.updateChild(
//                     newChildId: children[index]["_id"],
//                     newName: children[index]["name"],
//                     newAge:
//                     int.tryParse(children[index]["age"].toString()) ?? 0,
//                     newGender: children[index]["gender"],
//                     newHeight: children[index]["height"].toString(),
//                     newWeight: children[index]["weight"].toString(),
//                     newBmi: children[index]["bmi"].toString(),
//                     newImage: children[index]["image"] ?? "",
//                     isWaterIntakeTarget: children[index]["isWaterIntakeTarget"] ?? false,
//                     isProteinTarget: children[index]["isProteinTarget"] ?? false,
//                   );
//                   await Services.AddDeviceID(children[index]["_id"].toString() ?? "");
//                   Get.off(
//                         () => BottomNavigation(
//                       index: 6,
//                       age: int.tryParse(children[index]["age"].toString()) ?? 0,
//                       gender: children[index]["gender"],
//                       bmi: children[index]["bmi"].toString(),
//                       childId: children[index]["_id"].toString(),
//                     ),
//                     duration: const Duration(milliseconds: 600),
//                     transition: Transition.rightToLeft,
//                   );
//
//                   setState(() {
//                     isLoading = false;
//                   });
//                   Navigator.pop(context);
//                 },
//               );
//             }),
//             Divider(),
//             ListTile(
//               leading: Icon(Icons.add),
//               title: Text("Add Account"),
//               onTap: () async {
//                 setState(() {
//                   isLoading = true;
//                 });
//
//                 var result = await Get.to(
//                       () => AddChildPage1(),
//                   duration: const Duration(milliseconds: 600),
//                   transition: Transition.rightToLeft,
//                 );
//
//                 setState(() {
//                   isLoading = false;
//                 });
//
//                 if (result != null) {
//                   setState(() {
//                     _fetchChildren();
//                   });
//                 }
//               },
//             ),
//             SizedBox(height: 10),
//           ],
//         );
//       },
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onLongPress: () {
//         if (_selectedIndex == 5) {
//           _showAccountSwitcher(context); // Only show when already on profile
//         }
//       },
//
//       child: Scaffold(
//         body: _pages[_selectedIndex],
//         bottomNavigationBar: Container(
//           decoration: BoxDecoration(
//             color: Theme.of(context).scaffoldBackgroundColor,
//             boxShadow: [
//               BoxShadow(
//                 color: Colors.black.withOpacity(0.1),
//                 blurRadius: 10,
//                 offset: Offset(0, -2),
//               ),
//             ],
//             borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
//           ),
//           child: BottomNavigationBar(
//             currentIndex: _selectedIndex,
//             type: BottomNavigationBarType.fixed,
//             backgroundColor: Colors.transparent, // Use container's color
//             elevation: 0, // Remove default shadow
//             selectedItemColor: Theme.of(context).primaryColor,
//             unselectedItemColor: Theme.of(context).primaryColor.withOpacity(0.4),
//             showSelectedLabels: false,
//             showUnselectedLabels: false,
//             onTap: (index) {
//               if (index == 0) { // Home button tapped
//                 _handleHomeButtonTap();
//               }
//               setState(() {
//                 _selectedIndex = index;
//               });
//             },
//             items: [
//               BottomNavigationBarItem(
//                 icon: Icon(Icons.home_outlined, size: 28),
//                 activeIcon: Icon(Icons.home, size: 28),
//                 label: '',
//               ),
//               BottomNavigationBarItem(
//                 icon: Icon(Icons.calendar_month_outlined, size: 28),
//                 activeIcon: Icon(Icons.calendar_month_rounded, size: 28),
//                 label: '',
//               ),
//               BottomNavigationBarItem(
//                 icon: FaIcon(FontAwesomeIcons.trophy, size: 23),
//                 activeIcon: FaIcon(FontAwesomeIcons.trophy, size: 23, color: Theme.of(context).primaryColor),
//                 label: '',
//               ),
//               BottomNavigationBarItem(
//                 icon: Icon(Icons.fiber_smart_record_outlined, size: 28),
//                 activeIcon: Icon(Icons.fiber_smart_record_rounded, size: 28),
//                 label: '',
//               ),
//               // BottomNavigationBarItem(
//               //   icon: FaIcon(FontAwesomeIcons.fire, size: 23),
//               //   activeIcon:FaIcon(FontAwesomeIcons.fire, size: 23),
//               //   label: '',
//               // ),
//               BottomNavigationBarItem(
//                 icon: Icon(Icons.dynamic_feed_outlined, size: 28),
//                 activeIcon: Icon(Icons.dynamic_feed_rounded, size: 28),
//                 label: '',
//               ),
//               BottomNavigationBarItem(
//                 icon: Icon(Icons.person_outline, size: 28),
//                 activeIcon: Icon(Icons.person, size: 28),
//                 label: '',
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }

import 'package:dietplanner/CustomizedChallenges/category/createcategorypage.dart';
import 'package:dietplanner/Extras/MonitorProcess.dart';
import 'package:dietplanner/Challenges/ChallengesList.dart';
import 'package:dietplanner/GetX/GetXController.dart';
import 'package:dietplanner/Profile/ProfilePage.dart';
import 'package:dietplanner/Screens/homeScreen.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:hive/hive.dart';
import '../Chat/Feeds.dart';
import '../Feed/LikeCommentsNotification.dart';
import '../Feed/PostModel.dart';
import '../GetX/PrePlanController.dart';
import '../GetX/WaterIntake1.dart';
import '../Olympics/AllGames.dart';
import '../Profile/PostScreenDetail.dart';
import '../Screens/LastSixDaysHistory.dart';
import '../Services/Services.dart';
import '../UI/AddChild.dart';
import '../main.dart';


class BottomNavigation extends StatefulWidget {
  // final int index;
  // final int tab;
  // final int age;
  // final String gender;
  // final String bmi;
  // final String childId;
  //
  // const BottomNavigation({
  //   super.key,
  //   this.index = 0,
  //   this.tab = 0,
  //   required this.age,
  //   required this.gender,
  //   required this.bmi,
  //   required this.childId,
  final int? index;
  final int? tab;
  final int? age;
  final String? gender;
  final String? bmi;
  final String? childId;
  final String? postId; // for single post view
  final bool? isRunning;
  final Widget? initialPage;

  const BottomNavigation({
    super.key,
    this.index,
    this.tab,
    this.age,
    this.gender,
    this.bmi,
    this.childId,
    this.postId,
    this.isRunning,
    this.initialPage,
  });

  @override
  State<BottomNavigation> createState() => _BottomNavigationState();
}

class _BottomNavigationState extends State<BottomNavigation> {
  final FoodController controller = Get.put(FoodController());
  final GlobalKey<FeedsPageState> _feedsPageKey = GlobalKey<FeedsPageState>();
  int _selectedIndex = 0;
  bool isLoading = false;
  Widget? _overrideInitialPage;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.index ?? 0;
    _fetchChildren();
    _fetchYourSelf();
    _overrideInitialPage = widget.initialPage;
    // _updatedeviceId();
  }

  final FoodController childController = Get.put(FoodController());
  final PlanController controller1 = Get.put(PlanController());
  final WaterIntakeController controller3 = Get.put(WaterIntakeController());
  DateTime? _lastHomeTap;
  static const int _doubleTapTimeout = 300;
  List children = [];
  List parent = [];

  void _handleHomeButtonTap() {
    final now = DateTime.now();
    if (_lastHomeTap != null &&
        now.difference(_lastHomeTap!) < Duration(milliseconds: _doubleTapTimeout)) {
      if (_selectedIndex == 0) {
        _triggerFeedsRefresh();
      }
    }
    _lastHomeTap = now;
  }
  void _triggerFeedsRefresh() {
    if (_feedsPageKey.currentState != null) {
      _feedsPageKey.currentState!.refreshData();
    }
  }

  Future<void> _fetchChildren() async {
    String? PhoneNumber = Services.pref.getString("mobileno");

    if (PhoneNumber == null || PhoneNumber.isEmpty) {
      print("Error: parentId is null or empty");
      return;
    }

    try {
      List<Map<String, dynamic>> childrenData =
      await Services.getChildren(PhoneNumber);

      if (mounted) {
        setState(() {
          children = childrenData;
        });
      }
    } catch (e) {
      print("Error fetching children: $e");
      Get.snackbar("Error", "Failed to load children data");
    }
  }

  Future<void> _fetchYourSelf() async {
    String? userId = Services.pref.getString("parentId");

    if (userId == null || userId.isEmpty) {
      print("Error: parentId is null or empty");
      return;
    }

    try {
      List<Map<String, dynamic>> parentData =
      await Services.getYourself(userId);

      if (mounted) {
        setState(() {
          parent = parentData;
        });
      }
    } catch (e) {
      print("Error fetching children: $e");
      Get.snackbar("Error", "Failed to load children data");
    }
  }

  // Future<void> _updatedeviceId() async {
  //   await Services.updateDeviceId(widget.childId.toString());
  // }
  // final GlobalKey<FeedsPageState> _feedsPageKey = GlobalKey<FeedsPageState>();
  // DateTime? _lastTapTime;

  List<Widget> get _pages => [
    FeedsPage(key: _feedsPageKey),

    CalendarPage(),
    ChallengeList(),

    ChallengeCreationPage(),
    // Allgames(),
    dashboardPage(
      age: widget.age ?? 0,
      gender: widget.gender ?? "Unknown",
      bmi: widget.bmi ?? "0",
      childId: widget.childId ?? "",
      // age: widget.age,
      // gender: widget.gender,
      // bmi: widget.bmi,
      // childId: widget.childId,
    ),
    ProfilePage(
      key: ValueKey(controller.childId.string),
      initialTabIndex: 0,
    ),
    if (widget.postId != null)
      SinglePostViewPage(postId: widget.postId!, isRunning: widget.isRunning!,),
  ];

  void _showAccountSwitcher(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      builder: (context) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[400],
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            SizedBox(height: 10),
            Text("Switch Account",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            Divider(),
            ...List.generate(children.length, (index) {
              return ListTile(
                leading: CircleAvatar(
                  backgroundImage: (children[index]['image'] != null &&
                      children[index]['image']!.isNotEmpty)
                      ? NetworkImage(children[index]['image']!)
                      : AssetImage('assets/profile.png') as ImageProvider,
                ),
                title: Text(children[index]['name']!),
                trailing: children[index]['_id'] == childController.childId.value
                    ? Icon(
                  Icons.check_circle,
                  color: Theme.of(context).primaryColor,
                )
                    : Icon(
                  Icons.radio_button_unchecked,
                  color: Colors.grey,
                ),
                onTap: () async{
                  setState(() {
                    isLoading = true;
                  });
                  await Services.RemoveDeviceID(childController.childId.toString() ?? "");
                  String gender =
                  children[index]["gender"] == "Female" ? "Girls" : "Boys";

                  childController.clearChild();
                  childController.clearMyFoods();

                  controller1.clearChild();
                  controller1.clearMyFoods();
                  controller3.clearWaterData();
                  await PostDetailScreen.clearCache();
                  final postBox = Hive.box<Post1>('postsBox');
                  await postBox.clear();
                  FeedsPage.clearCache();

                  childController.updateChild(
                    newChildId: children[index]["_id"],
                    newName: children[index]["name"],
                    newAge:
                    int.tryParse(children[index]["age"].toString()) ?? 0,
                    newGender: children[index]["gender"],
                    newHeight: children[index]["height"].toString(),
                    newWeight: children[index]["weight"].toString(),
                    newBmi: children[index]["bmi"].toString(),
                    newImage: children[index]["image"] ?? "",
                    newWaterTarget:
                    int.tryParse(children[index]["waterInTakeTarget"].toString()) ?? 0,
                    isWaterIntakeTarget: children[index]["isWaterIntakeTarget"] ?? false,
                    isProteinTarget: children[index]["isProteinTarget"] ?? false,
                  );

                  controller1.updateChild(
                    newChildId: children[index]["_id"],
                    newName: children[index]["name"],
                    newAge:
                    int.tryParse(children[index]["age"].toString()) ?? 0,
                    newGender: children[index]["gender"],
                    newHeight: children[index]["height"].toString(),
                    newWeight: children[index]["weight"].toString(),
                    newBmi: children[index]["bmi"].toString(),
                    newImage: children[index]["image"] ?? "",
                    isWaterIntakeTarget: children[index]["isWaterIntakeTarget"] ?? false,
                    isProteinTarget: children[index]["isProteinTarget"] ?? false,
                  );
                  await Services.AddDeviceID(children[index]["_id"].toString() ?? "");
                  Get.off(
                        () => BottomNavigation(
                      index: 5,
                      age: int.tryParse(children[index]["age"].toString()) ?? 0,
                      gender: children[index]["gender"],
                      bmi: children[index]["bmi"].toString(),
                      childId: children[index]["_id"].toString(),
                    ),
                    duration: const Duration(milliseconds: 600),
                    transition: Transition.rightToLeft,
                  );

                  setState(() {
                    isLoading = false;
                  });
                  Navigator.pop(context);
                },
              );
            }),
            Divider(),
            ListTile(
              leading: Icon(Icons.add),
              title: Text("Add Account"),
              onTap: () async {
                setState(() {
                  isLoading = true;
                });

                var result = await Get.to(
                      () => AddChildPage1(),
                  duration: const Duration(milliseconds: 600),
                  transition: Transition.rightToLeft,
                );

                setState(() {
                  isLoading = false;
                });

                if (result != null) {
                  setState(() {
                    _fetchChildren();
                  });
                }
              },
            ),
            SizedBox(height: 10),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: () {
        if (_selectedIndex == 5) {
          _showAccountSwitcher(context); // Only show when already on profile
        }
      },

      child: SafeArea(
        child: Scaffold(
          body:_overrideInitialPage ?? _pages[_selectedIndex],
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: Offset(0, -2),
                ),
              ],
              borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
            ),
            child: BottomNavigationBar(
              currentIndex: _selectedIndex,
              type: BottomNavigationBarType.fixed,
              backgroundColor: Colors.transparent, // Use container's color
              elevation: 0, // Remove default shadow
              selectedItemColor: Theme.of(context).primaryColor,
              unselectedItemColor: Theme.of(context).primaryColor.withOpacity(0.4),
              showSelectedLabels: false,
              showUnselectedLabels: false,
              onTap: (index) {
                if (index == 0) { // Home button tapped
                  _handleHomeButtonTap();
                }
                setState(() {
                  _selectedIndex = index;
                  _overrideInitialPage = null;
                });
              },
              items: [
                BottomNavigationBarItem(
                  icon: Icon(Icons.home_outlined, size: 28),
                  activeIcon: Icon(Icons.home, size: 28),
                  label: '',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.calendar_month_outlined, size: 28),
                  activeIcon: Icon(Icons.calendar_month_rounded, size: 28),
                  label: '',
                ),
                BottomNavigationBarItem(
                  icon: FaIcon(FontAwesomeIcons.trophy, size: 23),
                  activeIcon: FaIcon(FontAwesomeIcons.trophy, size: 23, color: Theme.of(context).primaryColor),
                  label: '',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.fiber_smart_record_outlined, size: 28),
                  activeIcon: Icon(Icons.fiber_smart_record_rounded, size: 28),
                  label: '',
                ),
                // BottomNavigationBarItem(
                //   icon: FaIcon(FontAwesomeIcons.fire, size: 23),
                //   activeIcon:FaIcon(FontAwesomeIcons.fire, size: 23),
                //   label: '',
                // ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.dynamic_feed_outlined, size: 28),
                  activeIcon: Icon(Icons.dynamic_feed_rounded, size: 28),
                  label: '',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.person_outline, size: 28),
                  activeIcon: Icon(Icons.person, size: 28),
                  label: '',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}