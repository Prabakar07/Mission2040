// import 'dart:async';
//
// import 'package:dietplanner/Services/Services.dart';
// import 'package:double_back_to_close_app/double_back_to_close_app.dart';
// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import 'package:get/get_core/src/get_main.dart';
// import 'package:intl/intl.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import '../../GetX/GetXController.dart';
// import '../userScreen/CustomizedChallengeIntro.dart';
//
// class ChallengeCreationPage extends StatefulWidget {
//   const ChallengeCreationPage({Key? key}) : super(key: key);
//
//   @override
//   _ChallengeCreationPageState createState() => _ChallengeCreationPageState();
// }
//
// class _ChallengeCreationPageState extends State<ChallengeCreationPage> {
//   final FoodController foodController = Get.isRegistered<FoodController>()
//       ? Get.find<FoodController>()
//       : Get.put(FoodController());
//   final _formKey = GlobalKey<FormState>();
//   String _categoryName = '';
//   String _challengeBy = '';
//   String _description = '';
//   List<bool> _isSelected = [false, false, false];
//   final List<String> challengeOptions = ['count', 'timer', 'map'];
//   final TextEditingController _challengeByController = TextEditingController();
//   bool _isLoading = false;
//   List<Map<String, dynamic>> _challenges = [];
//   bool _isFetchingChallenges = false;
//   Timer? _debounce;
//   bool _isSubmitting = false;
//
//   @override
//   void initState() {
//     super.initState();
//     _fetchChallenges();
//     getParentIdFromPrefs();
//     setState(() {
//
//     });
//
//     _challengeByController.text = _challengeBy;
//
//   }
//
//   Future<void> _fetchChallenges() async {
//     if (foodController.childId.value.isEmpty) return;
//
//     setState(() {
//       _isFetchingChallenges = true;
//     });
//
//     try {
//       final challenges = await Services.getCustomizedChallengesByChildId(
//         foodController.childId.value,
//       );
//       setState(() {
//         _challenges = challenges;
//       });
//     } catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('Failed to load challenges: $e')),
//       );
//     } finally {
//       setState(() {
//         _isFetchingChallenges = false;
//       });
//     }
//   }
//
//   void getParentIdFromPrefs() async {
//     final SharedPreferences pref = await SharedPreferences.getInstance();
//     final String? parentId = pref.getString("parentId");
//
//     if (parentId != null) {
//       print("Parent ID: $parentId");
//     } else {
//       print("Parent ID not found.");
//     }
//   }
//
//   void _showChallengeCreationSheet() {
//     showModalBottomSheet(
//       context: context,
//       isScrollControlled: true,
//       backgroundColor: Theme.of(context).cardColor,
//       builder: (context) {
//         return StatefulBuilder(
//           builder: (BuildContext context, StateSetter modalSetState) {
//             return SingleChildScrollView(
//               padding: EdgeInsets.only(
//                 bottom: MediaQuery.of(context).viewInsets.bottom,
//               ),
//               child: Container(
//                 constraints: BoxConstraints(
//                   minHeight: MediaQuery.of(context).size.height * 0.5,
//                   maxHeight: MediaQuery.of(context).size.height * 0.9,
//                 ),
//                 padding: const EdgeInsets.all(20),
//                 decoration: BoxDecoration(
//                   borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//                   boxShadow: [
//                     BoxShadow(
//                       color: Colors.black.withOpacity(0.1),
//                       blurRadius: 10,
//                       spreadRadius: 5,
//                     ),
//                   ],
//                 ),
//                 child: Form(
//                   key: _formKey,
//                   child: Column(
//                     mainAxisSize: MainAxisSize.min,
//                     children: [
//                       Text(
//                         'Create New Challenge',
//                         style: TextStyle(
//                           fontSize: 20,
//                           fontWeight: FontWeight.bold,
//                           color: Theme.of(context).primaryColor,
//                         ),
//                       ),
//                       const SizedBox(height: 20),
//                       ToggleButtons(
//                         children: challengeOptions
//                             .map(
//                               (text) => Padding(
//                             padding: const EdgeInsets.symmetric(horizontal: 12),
//                             child: Text(
//                               text.toUpperCase(),
//                               style: const TextStyle(
//                                 fontSize: 16,
//                                 fontWeight: FontWeight.w600,
//                               ),
//                             ),
//                           ),
//                         )
//                             .toList(),
//                         isSelected: _isSelected,
//                         onPressed: (int index) {
//                           modalSetState(() {
//                             for (int i = 0; i < _isSelected.length; i++) {
//                               _isSelected[i] = i == index;
//                             }
//                             _challengeBy = challengeOptions[index];
//                             _challengeByController.text = _challengeBy;
//                           });
//                         },
//                         color: Colors.grey,
//                         selectedColor: Colors.white,
//                         fillColor: Color(0xFF06A357),
//                         borderColor: Color(0xFF06A357),
//                         selectedBorderColor: Color(0xFF06A357),
//                         borderRadius: BorderRadius.circular(12),
//                         constraints: const BoxConstraints(minHeight: 40, minWidth: 80),
//                       ),
//                      // const SizedBox(height: 16),
//                       // TextFormField(
//                       //   controller: _challengeByController,
//                       //   decoration: InputDecoration(
//                       //     labelText: 'Challenge By',
//                       //     labelStyle: TextStyle(
//                       //       color: Color(0xFF06A357),
//                       //       fontWeight: FontWeight.w500,
//                       //     ),
//                       //     hintText: 'Select from above',
//                       //     hintStyle: TextStyle(color: Colors.grey.shade400),
//                       //     filled: true,
//                       //     fillColor: Colors.black26,
//                       //     border: OutlineInputBorder(
//                       //       borderRadius: BorderRadius.circular(12),
//                       //       borderSide: BorderSide.none,
//                       //     ),
//                       //     enabledBorder: OutlineInputBorder(
//                       //       borderRadius: BorderRadius.circular(12),
//                       //       borderSide: BorderSide(color: Color(0xFF06A357), width: 1.5),
//                       //     ),
//                       //     focusedBorder: OutlineInputBorder(
//                       //       borderRadius: BorderRadius.circular(12),
//                       //       borderSide: BorderSide(color: Colors.white60, width: 2),
//                       //     ),
//                       //     contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
//                       //   ),
//                       //   readOnly: true,
//                       //   onTap: () {
//                       //     ScaffoldMessenger.of(context).showSnackBar(
//                       //       const SnackBar(
//                       //         content: Text('Please select challenge type from the toggle buttons above'),
//                       //       ),
//                       //     );
//                       //   },
//                       // ),
//                       const SizedBox(height: 16),
//                       TextFormField(
//                         decoration: InputDecoration(
//                           labelText: 'Category Name',
//                           labelStyle: TextStyle(
//                             color: Color(0xFF06A357),
//                             fontWeight: FontWeight.w500,
//                           ),
//                           hintText: 'Enter category name',
//                           hintStyle: TextStyle(color: Colors.grey.shade400),
//                           filled: true,
//                           fillColor: Colors.black26,
//                           border: OutlineInputBorder(
//                             borderRadius: BorderRadius.circular(12),
//                             borderSide: BorderSide.none,
//                           ),
//                           enabledBorder: OutlineInputBorder(
//                             borderRadius: BorderRadius.circular(12),
//                             borderSide: BorderSide(color: Color(0xFF06A357), width: 1.5),
//                           ),
//                           focusedBorder: OutlineInputBorder(
//                             borderRadius: BorderRadius.circular(12),
//                             borderSide: BorderSide(color: Colors.white60, width: 2),
//                           ),
//                           errorBorder: OutlineInputBorder(
//                             borderRadius: BorderRadius.circular(12),
//                             borderSide: BorderSide(color: Colors.red.shade400, width: 1.5),
//                           ),
//                           focusedErrorBorder: OutlineInputBorder(
//                             borderRadius: BorderRadius.circular(12),
//                             borderSide: BorderSide(color: Colors.red.shade700, width: 2),
//                           ),
//                           contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
//                         ),
//                         validator: (value) {
//                           if (value == null || value.isEmpty) {
//                             return 'Please enter a category name';
//                           }
//                           return null;
//                         },
//                         onSaved: (value) => _categoryName = value!,
//                       ),
//                       const SizedBox(height: 16),
//                       TextFormField(
//                         decoration: InputDecoration(
//                           labelText: 'Description',
//                           labelStyle: TextStyle(
//                             color: Color(0xFF06A357),
//                             fontWeight: FontWeight.w500,
//                           ),
//                           hintText: 'Enter description',
//                           hintStyle: TextStyle(color: Colors.grey.shade400),
//                           filled: true,
//                           fillColor: Colors.black26,
//                           border: OutlineInputBorder(
//                             borderRadius: BorderRadius.circular(12),
//                             borderSide: BorderSide.none,
//                           ),
//                           enabledBorder: OutlineInputBorder(
//                             borderRadius: BorderRadius.circular(12),
//                             borderSide: BorderSide(color: Color(0xFF06A357), width: 1.5),
//                           ),
//                           focusedBorder: OutlineInputBorder(
//                             borderRadius: BorderRadius.circular(12),
//                             borderSide: BorderSide(color: Colors.white60, width: 2),
//                           ),
//                           contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
//                         ),
//                         maxLines: 3,
//                         onSaved: (value) => _description = value ?? '',
//                       ),
//                       const SizedBox(height: 20),
//                       ElevatedButton(
//                         onPressed: _isLoading ? null : _submitForm,
//                         style: ElevatedButton.styleFrom(
//                           minimumSize: const Size(double.infinity, 50),
//                           backgroundColor: Colors.white,
//                           shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(12),
//                           ),
//                           elevation: 3,
//                         ),
//                         child: _isLoading
//                             ? const CircularProgressIndicator(color: Colors.white)
//                             : const Text(
//                           'Save Challenge',
//                           style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ),
//             );
//           },
//         );
//       },
//     );
//   }
//
//   Future<void> _deleteCategory({
//     required String categoryId,
//     required String deletedBy,
//   }) async {
//     print('Attempting to delete category: $categoryId');
//
//     bool? shouldDelete = await Get.bottomSheet<bool>(
//       Container(
//         padding: const EdgeInsets.all(20),
//         decoration: BoxDecoration(
//           color: Get.theme.cardColor,
//           borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
//         ),
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Text('Delete Challenge?', style: Get.textTheme.titleLarge),
//             SizedBox(height: 10),
//             Text(
//               'This will permanently remove the challenge',
//               style: Get.textTheme.bodyMedium,
//             ),
//             const SizedBox(height: 20),
//             Row(
//               children: [
//                 Expanded(
//                   child: OutlinedButton(
//                     onPressed: () {
//                       print('Deletion cancelled by user');
//                       Get.back(result: false);
//                     },
//                     child: const Text('Cancel'),
//                   ),
//                 ),
//                 const SizedBox(width: 10),
//                 Expanded(
//                   child: ElevatedButton(
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: Colors.red,
//                     ),
//                     onPressed: () {
//                       print('User confirmed deletion');
//                       Get.back(result: true);
//                     },
//                     child: const Text('Delete'),
//                   ),
//                 ),
//               ],
//             ),
//           ],
//         ),
//       ),
//       isDismissible: true,
//     );
//
//     if (shouldDelete == true) {
//       try {
//         print('Proceeding with deletion...');
//         final result = await Services.deleteChallengeCategory(
//           categoryId: categoryId,
//           deletedBy: deletedBy,
//         );
//
//         print('API Response: $result');
//
//         if (result['success'] == true) {
//           _fetchChallenges();
//           setState(() {});
//           print('Successfully deleted category');
//           Get.snackbar('Success', result['message'],duration: const Duration(seconds: 1),snackPosition: SnackPosition.BOTTOM,);
//         } else {
//           print('Failed to delete category');
//           Get.snackbar('Error', 'Failed to delete category',duration: const Duration(seconds: 1),snackPosition: SnackPosition.BOTTOM,);
//         }
//       } catch (e) {
//         print('Error during deletion: $e');
//         Get.snackbar('Error', e.toString(),duration: const Duration(seconds: 1),snackPosition: SnackPosition.BOTTOM,);
//       }
//     } else {
//       print('Deletion was cancelled');
//     }
//   }
//
//   void _submitForm() async {
//     // Prevent multiple submissions while debouncing or loading
//     if (_isLoading || _isSubmitting) return;
//
//     // Cancel any existing timer
//     if (_debounce?.isActive ?? false) _debounce!.cancel();
//
//     final SharedPreferences pref = await SharedPreferences.getInstance();
//     final String? parentId = pref.getString("parentId");
//
//     if (_formKey.currentState!.validate()) {
//       if (_challengeBy.isEmpty) {
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(content: Text('Please select a challenge type')),
//         );
//         return;
//       }
//
//       setState(() {
//         _isLoading = true;
//         _isSubmitting = true;
//       });
//
//       _formKey.currentState!.save();
//
//       // Debounce the actual API call
//       _debounce = Timer(const Duration(milliseconds: 500), () async {
//         try {
//           final response = await Services.createCategory(
//             categoryName: _categoryName,
//             childId: foodController.childId.value,
//             parentId: parentId?.toString() ?? "",
//             challengeBy: _challengeBy,
//             description: _description,
//           );
//
//           print('Response: $response');
//
//           Navigator.pop(context);
//           ScaffoldMessenger.of(context).showSnackBar(
//             const SnackBar(content: Text('Challenge created successfully!')),
//           );
//
//           // Refresh the challenges list after creation
//           await _fetchChallenges();
//
//           setState(() {
//             _isSelected = [false, false, false];
//             _challengeBy = '';
//             _challengeByController.text = '';
//             _isLoading = false;
//             _isSubmitting = false;
//           });
//           _formKey.currentState?.reset();
//         } catch (e) {
//           setState(() {
//             _isLoading = false;
//             _isSubmitting = false;
//           });
//           ScaffoldMessenger.of(context).showSnackBar(
//             SnackBar(content: Text('Failed to create challenge: $e')),
//           );
//         }
//       });
//     } else {
//       setState(() {
//         _isSubmitting = false;
//       });
//     }
//   }
//
//   @override
//   void dispose() {
//     _debounce?.cancel();
//     super.dispose();
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return SafeArea(
//       bottom: true,
//       top: true,
//       child: Scaffold(
//         appBar: AppBar(
//           title:  Text('Custom Challenges'),
//           foregroundColor: Colors.white,
//         ),
//         body: DoubleBackToCloseApp(
//             snackBar: SnackBar(
//               content: Row(
//                 children:  [
//                   Icon(Icons.arrow_back_ios_new, color:Colors.red),
//                   SizedBox(width: 10),
//                   Expanded(
//                     child: Text(
//                       'Heading out? Tap back again to exit...',
//                       style: TextStyle(fontWeight: FontWeight.w600,color:Theme.of(context).primaryColor),
//                     ),
//                   ),
//                 ],
//               ),
//               backgroundColor: Colors.grey,
//               behavior: SnackBarBehavior.floating,
//               margin: EdgeInsets.all(16),
//               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//               duration: Duration(seconds: 2),
//             ),
//             child: _buildBody()),
//         floatingActionButton: FloatingActionButton(
//           onPressed: _showChallengeCreationSheet,
//           child: const Icon(Icons.add),
//           backgroundColor: Color(0xFF06A357),
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(10),
//           ),
//         ),
//         floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
//       ),
//     );
//   }
//
//   Widget _buildChallengeSkeleton() {
//     return Card(
//       margin: EdgeInsets.only(bottom: 16),
//       elevation: 4,
//       color: Theme.of(context).cardColor,
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.circular(12),
//       ),
//       child: Padding(
//         padding: EdgeInsets.all(16),
//         child: Row(
//           mainAxisAlignment: MainAxisAlignment.start,
//           children: [
//             Container(
//                 width: 50,
//                 height: 50,
//                 margin: EdgeInsets.only(right: 12),
//                 decoration: BoxDecoration(
//                   borderRadius: BorderRadius.circular(8),
//                 ),
//                 child:Icon(Icons.circle_outlined,size: 50,color: Colors.grey.shade700,)
//             ),
//             Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Container(
//                     width: double.infinity,
//                     height: 30,
//                     margin: EdgeInsets.only(bottom: 6),
//                     decoration: BoxDecoration(
//                       color: Colors.grey.shade800,
//                       borderRadius: BorderRadius.circular(4),
//                     ),
//                   ),
//
//                   Container(
//                     width: 120,
//                     height: 14,
//                     decoration: BoxDecoration(
//                       color: Colors.grey.shade800,
//                       borderRadius: BorderRadius.circular(4),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _buildBody() {
//     if (_isFetchingChallenges) {
//       return ListView.builder(
//         padding: EdgeInsets.all(15),
//         itemCount: 3,
//         itemBuilder: (context, index) {
//           return Column(
//             children: [
//               _buildChallengeSkeleton(),
//               SizedBox(height: 10),
//               _buildChallengeSkeleton(),
//             ],
//           );
//         },
//       );
//     }
//
//     if (_challenges.isEmpty) {
//       return Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(Icons.emoji_events, size: 64, color: Colors.grey),
//             SizedBox(height: 16),
//             Text(
//               'No challenges yet',
//               style: TextStyle(fontSize: 18, color: Colors.grey),
//             ),
//             Text(
//               'Tap the + button to create one',
//               style: TextStyle(color: Colors.grey),
//             ),
//           ],
//         ),
//       );
//     }
//
//     return ListView.builder(
//       padding: EdgeInsets.all(16),
//       itemCount: _challenges.length,
//       itemBuilder: (context, index) {
//         return _buildChallengeCard(_challenges[index]);
//       },
//     );
//   }
//
//   Widget _buildChallengeCard(Map<String, dynamic> challenge) {
//     final DateTime createdAt = DateTime.parse(challenge['createdAt']);
//     final String formattedDate = DateFormat('dd/MMM/yyyy').format(createdAt);
//     return GestureDetector(
//       onLongPress: () => _deleteCategory(
//           categoryId: challenge['_id'],
//           deletedBy:  challenge['_id']
//       ),
//       onTap: () {
//         Get.to(() => CountIntroPage(challenge: challenge));
//       },
//       child: Card(
//         margin: EdgeInsets.only(bottom: 16),
//         elevation: 4,
//         color: Theme.of(context).cardColor,
//         shape: RoundedRectangleBorder(
//           borderRadius: BorderRadius.circular(12),
//         ),
//         child: Padding(
//           padding: EdgeInsets.all(16),
//           child: Row(
//             mainAxisAlignment: MainAxisAlignment.start,
//             children: [
//               // Left-side Icon
//               Padding(
//                 padding: EdgeInsets.only(right: 12.0),
//                 child: Center(
//                   child: Icon(
//                     challenge['challengeBy'] == 'map'
//                         ? Icons.share_location_sharp
//                         : challenge['challengeBy'] == 'timer'
//                         ? Icons.timer
//                         : challenge['challengeBy'] == 'count'
//                         ? Icons.fiber_smart_record_outlined
//                         : Icons.help_outline,
//                     size: 50,
//                     color: Color(0xFF06A357),
//                   ),
//                 ),
//               ),
//
//               // Challenge details
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Row(
//                       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                       children: [
//                         Expanded(
//                           child: Text(
//                             challenge['categoryName'] ?? 'No Category',
//                             style: TextStyle(
//                               fontSize: 18,
//                               fontWeight: FontWeight.bold,
//                               color: Theme.of(context).primaryColor,
//                             ),
//                           ),
//                         ),
//                         Chip(
//                           side: BorderSide.none,
//                           backgroundColor: Theme.of(context).cardColor,
//                           materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
//                           padding: EdgeInsets.zero,
//                           label: Text(
//                             challenge['challengeBy']?.toUpperCase() ?? '',
//                             style: TextStyle(
//                               color:
//                                    Color(0xFF06A357)
//
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//
//                     //
//                     // if (challenge['description'] != null && challenge['description'].toString().trim().isNotEmpty)
//                     //   Text(
//                     //     challenge['description'],
//                     //     style: TextStyle(
//                     //       color: Theme.of(context).primaryColor.withOpacity(0.6),
//                     //     ),
//                     //   ),
//                     // SizedBox(height: 6),
//                     //
//                     //
//                     //
//                     // // Type and Created At
//                     Row(
//                       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                       children: [
//                         Row(
//                           children: [
//                             Icon(
//                               Icons.calendar_today,
//                               size: 12,
//                               color: Color(0xFF06A357),
//                             ),
//                             SizedBox(width: 4),
//                             Text(
//                               'Since $formattedDate',
//                               style: TextStyle(
//                                 color: Colors.grey.shade600,
//                                 fontSize: 12,
//                               ),
//                             ),
//                           ],
//                         ),
//                       ],
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }


import 'dart:async';
import 'package:dietplanner/Services/Services.dart';
import 'package:double_back_to_close_app/double_back_to_close_app.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../GetX/GetXController.dart';
import '../userScreen/CustomizedChallengeIntro.dart';

class ChallengeCreationPage extends StatefulWidget {
  const ChallengeCreationPage({Key? key}) : super(key: key);

  @override
  _ChallengeCreationPageState createState() => _ChallengeCreationPageState();
}

class _ChallengeCreationPageState extends State<ChallengeCreationPage> {
  final FoodController foodController = Get.find<FoodController>();
  final _formKey = GlobalKey<FormState>();
  String _categoryName = '';
  String _challengeBy = '';
  String _description = '';
  List<bool> _isSelected = [false, false, false];
  final List<String> challengeOptions = ['count', 'timer', 'map'];
  final TextEditingController _challengeByController = TextEditingController();
  Timer? _debounce;
  bool _isSubmitting = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final routeArgs = ModalRoute.of(context)?.settings.arguments;
    if (routeArgs != null && (routeArgs as Map)['refresh'] == true) {
      _fetchChallenges();
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchChallenges();
    });
    getParentIdFromPrefs();
    _challengeByController.text = _challengeBy;
  }

  Future<void> _fetchChallenges() async {
    if (foodController.childId.value.isEmpty) return;

    // Use controller to fetch challenges
    await foodController.fetchChallenges(foodController.childId.value);
  }

  void getParentIdFromPrefs() async {
    final SharedPreferences pref = await SharedPreferences.getInstance();
    final String? parentId = pref.getString("parentId");

    if (parentId != null) {
      print("Parent ID: $parentId");
    } else {
      print("Parent ID not found.");
    }
  }

  void _showChallengeCreationSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter modalSetState) {
            return SingleChildScrollView(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                constraints: BoxConstraints(
                  minHeight: MediaQuery.of(context).size.height * 0.5,
                  maxHeight: MediaQuery.of(context).size.height * 0.9,
                ),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Create New Challenge',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).primaryColor,
                        ),
                      ),
                      const SizedBox(height: 20),
                      ToggleButtons(
                        children: challengeOptions
                            .map(
                              (text) => Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              text.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        )
                            .toList(),
                        isSelected: _isSelected,
                        onPressed: (int index) {
                          modalSetState(() {
                            for (int i = 0; i < _isSelected.length; i++) {
                              _isSelected[i] = i == index;
                            }
                            _challengeBy = challengeOptions[index];
                            _challengeByController.text = _challengeBy;
                          });
                        },
                        color: Colors.grey,
                        selectedColor: Colors.white,
                        fillColor: Color(0xFF06A357),
                        borderColor: Color(0xFF06A357),
                        selectedBorderColor: Color(0xFF06A357),
                        borderRadius: BorderRadius.circular(12),
                        constraints: const BoxConstraints(minHeight: 40, minWidth: 80),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        decoration: InputDecoration(
                          labelText: 'Category Name',
                          labelStyle: TextStyle(
                            color: Color(0xFF06A357),
                            fontWeight: FontWeight.w500,
                          ),
                          hintText: 'Enter category name',
                          hintStyle: TextStyle(color: Colors.grey.shade400),
                          filled: true,
                          fillColor: Colors.black26,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Color(0xFF06A357), width: 1.5),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.white60, width: 2),
                          ),
                          errorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.red.shade400, width: 1.5),
                          ),
                          focusedErrorBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.red.shade700, width: 2),
                          ),
                          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter a category name';
                          }
                          return null;
                        },
                        onSaved: (value) => _categoryName = value!,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        decoration: InputDecoration(
                          labelText: 'Description',
                          labelStyle: TextStyle(
                            color: Color(0xFF06A357),
                            fontWeight: FontWeight.w500,
                          ),
                          hintText: 'Enter description',
                          hintStyle: TextStyle(color: Colors.grey.shade400),
                          filled: true,
                          fillColor: Colors.black26,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Color(0xFF06A357), width: 1.5),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.white60, width: 2),
                          ),
                          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        ),
                        maxLines: 3,
                        onSaved: (value) => _description = value ?? '',
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: foodController.isLoadingChallenges.value ? null : _submitForm,
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 50),
                          backgroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 3,
                        ),
                        child: foodController.isLoadingChallenges.value
                            ? const CircularProgressIndicator(color: Colors.white)
                            : const Text(
                          'Save Challenge',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _deleteCategory({
    required String categoryId,
    required String deletedBy,
  }) async {
    print('Attempting to delete category: $categoryId');

    bool? shouldDelete = await Get.bottomSheet<bool>(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Get.theme.cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Delete Challenge?', style: Get.textTheme.titleLarge),
            SizedBox(height: 10),
            Text(
              'This will permanently remove the challenge',
              style: Get.textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      print('Deletion cancelled by user');
                      Get.back(result: false);
                    },
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                    ),
                    onPressed: () {
                      print('User confirmed deletion');
                      Get.back(result: true);
                    },
                    child: const Text('Delete'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      isDismissible: true,
    );

    if (shouldDelete == true) {
      try {
        print('Proceeding with deletion...');
        final result = await Services.deleteChallengeCategory(
          categoryId: categoryId,
          deletedBy: deletedBy,
        );

        print('API Response: $result');

        if (result['success'] == true) {
          // Refresh challenges using controller
          await _fetchChallenges();
          Get.snackbar('Success', result['message'],duration: const Duration(seconds: 1),snackPosition: SnackPosition.BOTTOM,);
        } else {
          print('Failed to delete category');
          Get.snackbar('Error', 'Failed to delete category',duration: const Duration(seconds: 1),snackPosition: SnackPosition.BOTTOM,);
        }
      } catch (e) {
        print('Error during deletion: $e');
        Get.snackbar('Error', e.toString(),duration: const Duration(seconds: 1),snackPosition: SnackPosition.BOTTOM,);
      }
    } else {
      print('Deletion was cancelled');
    }
  }

  void _submitForm() async {
    if (foodController.isLoadingChallenges.value || _isSubmitting) return;

    if (_debounce?.isActive ?? false) _debounce!.cancel();

    final SharedPreferences pref = await SharedPreferences.getInstance();
    final String? parentId = pref.getString("parentId");

    if (_formKey.currentState!.validate()) {
      if (_challengeBy.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a challenge type')),
        );
        return;
      }

      setState(() {
        _isSubmitting = true;
      });

      _formKey.currentState!.save();

      _debounce = Timer(const Duration(milliseconds: 500), () async {
        try {
          final response = await Services.createCategory(
            categoryName: _categoryName,
            childId: foodController.childId.value,
            parentId: parentId?.toString() ?? "",
            challengeBy: _challengeBy,
            description: _description,
          );

          print('Response: $response');

          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Challenge created successfully!')),
          );

          // Refresh challenges using controller
          await _fetchChallenges();

          setState(() {
            _isSelected = [false, false, false];
            _challengeBy = '';
            _challengeByController.text = '';
            _isSubmitting = false;
          });
          _formKey.currentState?.reset();
        } catch (e) {
          setState(() {
            _isSubmitting = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to create challenge: $e')),
          );
        }
      });
    } else {
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        appBar: AppBar(
          title:  Text('Custom Challenges'),
          foregroundColor: Colors.white,
        ),
        body: RefreshIndicator(
          color: Colors.green,
          backgroundColor: Theme.of(context).cardColor,
          strokeWidth: 3,
          onRefresh: ()async{
            await _fetchChallenges();
          },
          child: DoubleBackToCloseApp(
              snackBar: SnackBar(
                content: Row(
                  children:  [
                    Icon(Icons.arrow_back_ios_new, color:Colors.red),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Heading out? Tap back again to exit...',
                        style: TextStyle(fontWeight: FontWeight.w600,color:Theme.of(context).primaryColor),
                      ),
                    ),
                  ],
                ),
                backgroundColor: Colors.grey,
                behavior: SnackBarBehavior.floating,
                margin: EdgeInsets.all(16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                duration: Duration(seconds: 2),
              ),
              child: Obx(() => _buildBody())),
        ), // Wrap with Obx to react to controller changes
        floatingActionButton: FloatingActionButton(
          onPressed: _showChallengeCreationSheet,
          child: const Icon(Icons.add),
          backgroundColor: Color(0xFF06A357),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      ),
    );
  }

  Widget _buildChallengeSkeleton() {
    return Card(
      margin: EdgeInsets.only(bottom: 16),
      elevation: 4,
      color: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Container(
                width: 50,
                height: 50,
                margin: EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                ),
                child:Icon(Icons.circle_outlined,size: 50,color: Colors.grey.shade700,)
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    height: 30,
                    margin: EdgeInsets.only(bottom: 6),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade800,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),

                  Container(
                    width: 120,
                    height: 14,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade800,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    // Use controller's loading state
    if (foodController.isLoadingChallenges.value) {
      return ListView.builder(
        padding: EdgeInsets.all(15),
        itemCount: 3,
        itemBuilder: (context, index) {
          return Column(
            children: [
              _buildChallengeSkeleton(),
              SizedBox(height: 10),
              _buildChallengeSkeleton(),
            ],
          );
        },
      );
    }

    // Use controller's challenges data
    if (foodController.challenges.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.emoji_events, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No challenges yet',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            Text(
              'Tap the + button to create one',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: EdgeInsets.all(16),
      itemCount: foodController.challenges.length,
      itemBuilder: (context, index) {
        return _buildChallengeCard(foodController.challenges[index]);
      },
    );
  }

  Widget _buildChallengeCard(Map<String, dynamic> challenge) {
    final DateTime createdAt = DateTime.parse(challenge['createdAt']);
    final String formattedDate = DateFormat('dd/MMM/yyyy').format(createdAt);
    return GestureDetector(
      onLongPress: () => _deleteCategory(
          categoryId: challenge['_id'],
          deletedBy:  challenge['_id']
      ),
      onTap: () {
        Get.to(() => CountIntroPage(challenge: challenge));
      },
      child: Card(
        margin: EdgeInsets.only(bottom: 16),
        elevation: 4,
        color: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(right: 12.0),
                child: Center(
                  child: Icon(
                    challenge['challengeBy'] == 'map'
                        ? Icons.share_location_sharp
                        : challenge['challengeBy'] == 'timer'
                        ? Icons.timer
                        : challenge['challengeBy'] == 'count'
                        ? Icons.fiber_smart_record_outlined
                        : Icons.help_outline,
                    size: 50,
                    color: Color(0xFF06A357),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            challenge['categoryName'] ?? 'No Category',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).primaryColor,
                            ),
                          ),
                        ),
                        Chip(
                          side: BorderSide.none,
                          backgroundColor: Theme.of(context).cardColor,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          padding: EdgeInsets.zero,
                          label: Text(
                            challenge['challengeBy']?.toUpperCase() ?? '',
                            style: TextStyle(
                                color: Color(0xFF06A357)
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today,
                              size: 12,
                              color: Color(0xFF06A357),
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Since $formattedDate',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}