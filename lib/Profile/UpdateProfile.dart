//
//
// import 'dart:async';
// import 'dart:convert';
// import 'dart:io';
// import 'package:file_picker/file_picker.dart';
// import 'package:flutter/cupertino.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:flutter_easyloading/flutter_easyloading.dart';
// import 'package:get/get.dart';
// import 'package:get/get_core/src/get_main.dart';
// import 'package:image_picker/image_picker.dart' as picker;
// import 'package:intl/intl.dart';
// import 'package:path/path.dart' as path;
// import '../BottomNavigation/BottomNavigation.dart';
// import '../Services/Services.dart';
// import '../UI/AddChild.dart';
//
// class EditProfileScreen extends StatefulWidget {
//   final Map<String, dynamic> profileDetails;
//
//   EditProfileScreen({required this.profileDetails});
//
//   @override
//   _EditProfileScreenState createState() => _EditProfileScreenState();
// }
//
// class _EditProfileScreenState extends State<EditProfileScreen> {
//   String originalUsername = "";
//   final _formKey = GlobalKey<FormState>();
//   late TextEditingController _usernameController;
//   late TextEditingController _nameController;
//   late TextEditingController _ageController;
//   late TextEditingController _heightController;
//   late TextEditingController _weightController;
//   late TextEditingController _bmiController;
//   late TextEditingController _dobController;
//   late TextEditingController _bioController;
//   bool _isSaving = false;
//   Timer? _debounceTimer;
//   bool _isButtonDisabled = false;
//
//
//   String? selectedGender;
//   final picker.ImagePicker _picker = picker.ImagePicker();
//
//   ///------------------------- for profile ----------------------///
//   File? profileImage;
//   String afterprofileImagePath = "";
//   String profileimageproof = "";
//   bool isUsernameAvailable = true; // Initially assume the username is available
//   String? usernameError; // To store error message for the username field
//   bool isCheckingUsername = false; //
//   DateTime? _selectedDate;
//   String formatDisplayDate(String date) {
//     final dt = DateTime.tryParse(date);
//     if (dt == null) return '';
//     return "${dt.day.toString().padLeft(2,'0')}/${dt.month.toString().padLeft(2,'0')}/${dt.year}";
//   }
//
//   @override
//   void initState() {
//     super.initState();
//     _usernameController =
//         TextEditingController(text: widget.profileDetails["username"] ?? '');
//     originalUsername = widget.profileDetails["username"];
//     _nameController =
//         TextEditingController(text: widget.profileDetails["name"] ?? "");
//     _bioController = TextEditingController(
//         text: widget.profileDetails["bio"] ?? '');
//     _dobController = TextEditingController(
//       text: widget.profileDetails["dateofBirth"] != null
//           ? formatDisplayDate(widget.profileDetails["dateofBirth"])
//           : '',
//     );
//     _ageController = TextEditingController(
//         text: widget.profileDetails["age"].toString() ?? "");
//     _heightController =
//         TextEditingController(text: widget.profileDetails["height"] ?? "");
//     _weightController =
//         TextEditingController(text: widget.profileDetails["weight"] ?? "");
//     _bmiController =
//         TextEditingController(text: widget.profileDetails["bmi"] ?? "");
//     selectedGender = widget.profileDetails["gender"] ?? "";
//     _heightController.addListener(calculateBMI);
//     _weightController.addListener(calculateBMI);
//     _usernameController.addListener(_checkUsernameAvailability);
//     if (widget.profileDetails["dateofBirth"] != null &&
//         widget.profileDetails["dateofBirth"].toString().isNotEmpty) {
//       try {
//         DateTime existingDob =
//         DateTime.parse(widget.profileDetails["dateofBirth"].toString());
//
//         _selectedDate = existingDob;
//
//         // Format date as yyyy-MM-dd
//         _dobController.text =
//         "${existingDob.day.toString().padLeft(2, '0')}-${existingDob.month.toString().padLeft(2, '0')}-${existingDob.year}";
//       } catch (e) {
//         print("Error parsing date: $e");
//         _dobController.text = ''; // fallback if parsing fails
//       }
//     } else {
//       _dobController.text = ''; // handle null/empty case
//     }
//     String? apiGender = widget.profileDetails["gender"];
//
//     if (apiGender != null) {
//       String normalized = apiGender.toLowerCase();
//
//       if  (["female", "woman", "women", "girl"].contains(normalized)) {
//         selectedGender = "Female";
//       }  else if(["male", "man", "men", "boy"].contains(normalized)) {
//         selectedGender = "Male"; // match your genderOption label
//       }else {
//         selectedGender = ""; // no match, keep empty
//       }
//     }
//
//   }
//   void _debouncedUpdate() {
//     if (_isButtonDisabled) return;
//
//     setState(() => _isButtonDisabled = true);
//
//     if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
//
//
//     _debounceTimer = Timer(const Duration(seconds: 2), () {
//       if (mounted) {
//         setState(() => _isButtonDisabled = false);
//       }
//     });
//
//     _handleUpdate();
//   }
//   Future<void> _checkUsernameAvailability() async {
//     final username = _usernameController.text.trim().toLowerCase();
//
//     // Skip checking if username is same as original
//     if (username == originalUsername) {
//       setState(() {
//         isUsernameAvailable = true;
//         usernameError = null;
//       });
//       return;
//     }
//
//     setState(() {
//       isCheckingUsername = true;
//       usernameError = null;
//     });
//
//     try {
//       final response = await Services.checkUniqueUsername(username);
//       setState(() {
//         isCheckingUsername = false;
//         if (response["success"] == true) {
//           isUsernameAvailable = true;
//           usernameError = null;
//         } else {
//           isUsernameAvailable = false;
//           usernameError =
//               response["message"] ?? "Username is already taken";
//         }
//       });
//     } catch (e) {
//       setState(() {
//         isCheckingUsername = false;
//         isUsernameAvailable = false;
//         usernameError = "Error checking username availability";
//       });
//     }
//   }
//
//   Future<void> _selectDate(BuildContext context) async {
//     final DateTime? picked = await showDatePicker(
//       context: context,
//       initialDate: _selectedDate ?? DateTime.now(),
//       firstDate: DateTime(1900),
//       lastDate: DateTime.now(),
//       initialEntryMode: DatePickerEntryMode.calendarOnly, // This disables the input mode
//       builder: (BuildContext context, Widget? child) {
//         return Theme(
//           data: ThemeData.light().copyWith(
//             colorScheme: ColorScheme.light(
//               primary: Colors.blueGrey,
//               onPrimary: Colors.white,
//             ),
//             dialogBackgroundColor: Colors.white,
//             // This hides the input mode toggle button
//             textButtonTheme: TextButtonThemeData(
//               style: TextButton.styleFrom(
//                 foregroundColor: Colors.black,
//               ),
//             ),
//           ),
//           child: MediaQuery(
//             // Remove the input toggle by filtering it out
//             data: MediaQuery.of(context).copyWith(
//               alwaysUse24HourFormat: true,
//             ),
//             child: Stack(
//               children: [
//                 child!,
//                 // This overlay hides the input toggle button
//                 Positioned(
//                   top: 16,
//                   right: 16,
//                   child: Container(
//                     width: 40,
//                     height: 40,
//                     color: Colors.white,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         );
//       },
//     );
//
//     if (picked != null && picked != _selectedDate) {
//       setState(() {
//         _selectedDate = picked;
//         _dobController.text = "${picked.day.toString().padLeft(2, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.year}";
//       });
//     }
//   }
//   Future<void> refresh() async {
//     try {
//       await Future.delayed(const Duration(seconds: 1));
//       setState(() {
//         _usernameController = TextEditingController(
//             text: widget.profileDetails["username"]?.toString() ?? "");
//         _nameController = TextEditingController(
//             text: widget.profileDetails["name"]?.toString() ?? "");
//         _dobController = TextEditingController(
//           text: widget.profileDetails["dateofBirth"] != null
//               ? formatDisplayDate(widget.profileDetails["dateofBirth"])
//               : '',
//         );
//         // _ageController = TextEditingController(
//         //     text: widget.profileDetails["age"]?.toString() ?? "");
//         _heightController = TextEditingController(
//             text: widget.profileDetails["height"]?.toString() ?? "");
//         _weightController = TextEditingController(
//             text: widget.profileDetails["weight"]?.toString() ?? "");
//         _bmiController = TextEditingController(
//             text: widget.profileDetails["bmi"]?.toString() ?? "");
//         _bioController = TextEditingController(
//             text: widget.profileDetails["bio"]?.toString() ?? "");
//         selectedGender = widget.profileDetails["gender"]?.toString() ?? "";
//         isUsernameAvailable = true;
//         usernameError = null;
//       });
//       _heightController.addListener(calculateBMI);
//       _weightController.addListener(calculateBMI);
//       _usernameController.addListener(_checkUsernameAvailability);
//     } catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text("Error refreshing data: $e")),
//       );
//     }
//   }
//
//   ///Upload Image
//   void imageSelection(String from) {
//     showModalBottomSheet(
//       isDismissible: false,
//       context: context,
//       shape: RoundedRectangleBorder(
//         borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//       ),
//       backgroundColor: Colors.black,
//       builder: (BuildContext bc) {
//         return SafeArea(
//           child: Container(
//             padding: const EdgeInsets.all(16),
//             decoration: BoxDecoration(
//               color: Colors.black,
//               borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//             ),
//             child: Column(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 Text(
//                   'Choose an Option',
//                   style: TextStyle(
//                     color: Colors.white,
//                     fontSize: 22,
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//                 const SizedBox(height: 12),
//                 ListTile(
//                   leading: Icon(Icons.photo_library, color: Colors.white),
//                   title: Text(
//                     'Photo Library',
//                     style: TextStyle(color: Colors.white, fontSize: 18),
//                   ),
//                   tileColor: Colors.black,
//                   shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(12),
//                   ),
//                   onTap: () {
//                     _fileFromGallery(from);
//                     Get.back();
//                   },
//                 ),
//                 const SizedBox(height: 10),
//                 // Camera
//                 ListTile(
//                   leading: Icon(Icons.photo_camera, color: Colors.white),
//                   title: Text(
//                     'Camera',
//                     style: TextStyle(color: Colors.white, fontSize: 18),
//                   ),
//                   tileColor: Colors.black,
//                   shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(12),
//                   ),
//                   onTap: () {
//                     _imgFromCamera(from);
//                     Get.back();
//                   },
//                 ),
//                 const SizedBox(height: 20),
//                 ElevatedButton(
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: Colors.red,
//                     foregroundColor: Colors.black,
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(10),
//                     ),
//                   ),
//                   onPressed: () => Get.back(),
//                   child: Text(
//                     'Cancel',
//                     style: TextStyle(color: Theme.of(context).primaryColor),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         );
//       },
//     );
//   }
//
//   _fileFromGallery(String from) async {
//     FilePickerResult? result = await FilePicker.platform.pickFiles(
//       type: FileType.custom,
//       allowedExtensions: ['jpg', 'jpeg', 'pdf'],
//     );
//     if (result != null) {
//       File file = File(result.files.single.path!);
//       _handleFileSelection(file, from);
//     }
//   }
//
//   _imgFromCamera(String from) async {
//     picker.XFile? image = await _picker.pickImage(
//         source: picker.ImageSource.camera, imageQuality: 100);
//     _handleImageSelection(image, from);
//   }
//
//   _handleFileSelection(File file, String from) {
//     final fileExtension = path.extension(file.path).toLowerCase();
//     final allowedExtensions = ['.jpg', '.jpeg', '.pdf'];
//
//     if (allowedExtensions.contains(fileExtension)) {
//       setState(() {
//         if (from == "Aadhaar") {
//           // setState(() {
//           //   aadhaarImage = file;
//           //   aadhaarimageproof = file.path.toString().split('/')[7];
//           // });
//         } else if (from == "Photo") {
//           setState(() {
//             profileImage = file;
//             profileimageproof = file.path.toString().split('/')[7];
//           });
//         }
//       });
//     } else {
//       EasyLoading.showInfo(
//           "Unsupported file format. Only jpg, jpeg, and pdf are allowed.");
//     }
//
//     if (mounted) setState(() {});
//   }
//
//   void _handleImageSelection(picker.XFile? image, String from) {
//     if (image?.path != null) {
//       final fileExtension = path.extension(image!.path).toLowerCase();
//       final allowedExtensions = ['.jpg', '.jpeg', '.pdf'];
//
//       if (allowedExtensions.contains(fileExtension)) {
//         setState(() {
//           if (from == "Aadhaar") {
//             // setState(() {
//             //   aadhaarImage = File(image!.path);
//             //   aadhaarimageproof = image.name;
//             // });
//           } else if (from == "Photo") {
//             setState(() {
//               profileImage = File(image!.path);
//               profileimageproof = image.name;
//             });
//           }
//         });
//       } else {
//         EasyLoading.showInfo(
//             "Unsupported file format. Only jpg, jpeg, and pdf are allowed.");
//       }
//     }
//     if (mounted) setState(() {});
//   }
//
//   void calculateBMI() {
//     double height = double.tryParse(_heightController.text) ?? 0;
//     double weight = double.tryParse(_weightController.text) ?? 0;
//
//     if (height > 0 && weight > 0) {
//       double heightInMeters = height / 100; // Convert cm to meters
//       double bmi = weight / (heightInMeters * heightInMeters);
//       _bmiController.text =
//           bmi.toStringAsFixed(2); // Set BMI value with 2 decimal places
//     } else {
//       _bmiController.text = "";
//     }
//   }
//
//   @override
//   void dispose() {
//     _debounceTimer?.cancel();
//     _usernameController.removeListener(_checkUsernameAvailability);
//     _usernameController.dispose();
//     _nameController.dispose();
//     _ageController.dispose();
//     _dobController.dispose();
//     _heightController.dispose();
//     _weightController.dispose();
//     _bmiController.dispose();
//     _bioController.dispose(); //
//     super.dispose();
//   }
//
//   Widget buildTextField(
//       String labelText, String hint, TextEditingController controller,
//       {bool isNumber = false, bool readOnly = false, bool isDate = false}) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         SizedBox(height: 10),
//         TextFormField(
//           style: TextStyle(color: Theme.of(context).primaryColor, fontSize: 14),
//           controller: controller,
//           readOnly: readOnly || isDate, // Make date fields read-only
//           decoration: InputDecoration(
//             label: Text(labelText),
//             labelStyle: TextStyle(color: Theme.of(context).primaryColor),
//             border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
//             errorText: controller == _usernameController ? usernameError : null,
//             suffixIcon: controller == _usernameController
//                 ? (controller.text.length < 3
//                 ? null
//                 : isCheckingUsername
//                 ? Padding(
//               padding: EdgeInsets.all(12.0),
//               child: SizedBox(
//                 height: 20,
//                 width: 20,
//                 child: CircularProgressIndicator(
//                   strokeWidth: 2,
//                   color: Colors.deepPurple,
//                 ),
//               ),
//             )
//                 : (isUsernameAvailable
//                 ? Icon(Icons.check_circle, color: Colors.green)
//                 : Icon(Icons.cancel, color: Colors.red)))
//                 : isDate
//                 ? IconButton(
//               icon: Icon(Icons.calendar_today,
//                   color: Theme.of(context).primaryColor),
//               onPressed: () => _selectDate(context),
//             )
//                 : null,
//           ),
//           keyboardType: isNumber ? TextInputType.number : TextInputType.text,
//           inputFormatters: isNumber
//               ? [
//             FilteringTextInputFormatter.digitsOnly,
//             LengthLimitingTextInputFormatter(2),
//             MaxNumberInputFormatter(17),
//           ]
//               : controller == _usernameController
//               ? [
//             FilteringTextInputFormatter.allow(RegExp(r'[a-z0-9._]')),
//             LowerCaseTextFormatter(),
//             LengthLimitingTextInputFormatter(30),
//           ]
//               : [],
//           validator: (value) {
//             if (controller == _usernameController) {
//               if (value == null || value.trim().isEmpty) {
//                 return "Username cannot be empty";
//               }
//               final username = value.toLowerCase();
//               if (!RegExp(r'^[a-z0-9._]{3,30}$').hasMatch(username)) {
//                 return "Only lowercase letters, numbers, . and _ allowed, 3–30 chars";
//               }
//               if (!isUsernameAvailable) {
//                 return usernameError ?? "Username is already taken";
//               }
//             } else if (controller == _dobController) {
//               if (value == null || value.isEmpty) {
//                 return "Please select date of birth";
//               }
//             } else if (controller == _nameController) {
//               if (value == null || value.trim().isEmpty) {
//                 return "Please enter a valid name";
//               }
//             }
//             return null;
//           },
//           onTap: isDate ? () => _selectDate(context) : null,
//         ),
//         SizedBox(height: 10),
//       ],
//     );
//   }
//   @override
//   Widget build(BuildContext context) {
//     return SafeArea(
//       bottom: true,
//       top: true,
//       child: Scaffold(
//         appBar: AppBar(
//           backgroundColor: Theme.of(context).scaffoldBackgroundColor,
//           title: Text("Edit Profile",
//               style: TextStyle(
//                   fontWeight: FontWeight.bold,
//                   color: Theme.of(context).primaryColor)),
//           leading: IconButton(
//             icon:
//             Icon(Icons.arrow_back_ios, color: Theme.of(context).primaryColor),
//             onPressed: () => Get.back(),
//           ),
//         ),
//         body: RefreshIndicator(
//           onRefresh: refresh,
//           child: SingleChildScrollView(
//             padding: EdgeInsets.all(16),
//             physics: AlwaysScrollableScrollPhysics(),
//             child: Form(
//               key: _formKey,
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.center,
//                 children: [
//                   Stack(
//                     alignment: Alignment.bottomRight,
//                     children: [
//                       Container(
//                         height: 150,
//                         width: 150,
//                         decoration: BoxDecoration(
//                           shape: BoxShape.circle,
//                           border:
//                           Border.all(color: Colors.grey.shade400, width: 2),
//                           boxShadow: [
//                             // BoxShadow(
//                             //   color: Colors.black12,
//                             //   blurRadius: 8,
//                             //   offset: Offset(0, 4),
//                             // ),
//                           ],
//                           image: DecorationImage(
//                             fit: BoxFit.cover,
//                             image: profileImage != null
//                                 ? FileImage(profileImage!)
//                                 : (widget.profileDetails["image"] != null
//                                 ? NetworkImage(Services.baseURL +
//                                 widget.profileDetails["image"])
//                                 : AssetImage("assets/profile.png"))
//                             as ImageProvider,
//                           ),
//                         ),
//                       ),
//                       Positioned(
//                         bottom: 8,
//                         right: 8,
//                         child: GestureDetector(
//                           onTap: () {
//                             setState(() {
//                               imageSelection("Photo");
//                             });
//                           },
//                           child: Container(
//                             padding: EdgeInsets.all(6),
//                             decoration: BoxDecoration(
//                               border: Border.all(color: Colors.grey),
//                               color: Theme.of(context).primaryColor,
//                               shape: BoxShape.circle,
//                               boxShadow: [
//                                 BoxShadow(
//                                   color: Colors.black26,
//                                   blurRadius: 6,
//                                 ),
//                               ],
//                             ),
//                             child: Icon(CupertinoIcons.pencil_outline, size: 20, color:Theme.of(context).scaffoldBackgroundColor),
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//
//                   SizedBox(height: 30),
//
//                   // Text Fields
//                   buildTextField("Username", "Unique name", _usernameController),
//                   buildTextField("Name", "Enter name", _nameController),
//                   buildTextField("Date of Birth", "Select Date of Birth", _dobController,
//                     isDate: true,),
//                   // buildTextField("Age", "Enter Age", _ageController,
//                   //     isNumber: true),
//                   Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text("Bio",
//                           style: TextStyle(
//                               fontWeight: FontWeight.bold,
//                               color: Theme.of(context).primaryColor)),
//                       SizedBox(height: 8),
//                       TextFormField(
//                         controller: _bioController,
//                         maxLines: 3,
//                         maxLength: 250,
//                         decoration: InputDecoration(
//                           hintText: "Tell us about yourself...",
//                           border: OutlineInputBorder(
//                             borderRadius: BorderRadius.circular(10),
//                           ),
//                         ),
//                         style: TextStyle(
//                             color: Theme.of(context).primaryColor,
//                             fontSize: 14),
//                       ),
//                     ],
//                   ),
//                   SizedBox(height: 10),
//
//                   // Gender Selection
//                   Align(
//                     alignment: Alignment.centerLeft,
//                     child: Text("Gender",
//                         style: TextStyle(fontWeight: FontWeight.bold)),
//                   ),
//                   SizedBox(height: 8),
//                   Row(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: [
//                       genderOption("Male", "assets/boyhead.png", Color(0xFF06A357),),
//                       SizedBox(width: 20),
//                       genderOption("Female", "assets/girlhead.png",Color(0xFF06A357)),
//                     ],
//                   ),
//                   SizedBox(height: 20),
//
//                   buildTextField(
//                       "Height (cm)", "Enter Height", _heightController),
//                   buildTextField(
//                       "Weight (kg)", "Enter Weight", _weightController),
//                   buildTextField("BMI", "", _bmiController, readOnly: true),
//                   SizedBox(height: 50),
//
//                   // Buttons
//                   Row(
//                     mainAxisAlignment: MainAxisAlignment.spaceEvenly,
//                     children: [
//                       OutlinedButton.icon(
//                         onPressed: () => Navigator.pop(context),
//                         // icon: Icon(Icons.close, color: Colors.red),
//                         label:
//                         Text("Cancel", style: TextStyle(color: Colors.red)),
//                         style: OutlinedButton.styleFrom(
//                           foregroundColor: Colors.red,
//                           side: BorderSide(color: Colors.red),
//                           shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(12),
//                           ),
//                           padding:
//                           EdgeInsets.symmetric(horizontal: 20, vertical: 14),
//                           textStyle: TextStyle(
//                               fontSize: 18, fontWeight: FontWeight.w500),
//                         ),
//                       ),
//                       ElevatedButton.icon(
//                         onPressed: _isButtonDisabled || _isSaving ? null : _debouncedUpdate,
//                         label: _isSaving
//                             ? SizedBox(
//                           height: 18,
//                           width: 18,
//                           child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
//                         )
//                             : Text("Update", style: TextStyle(color: Colors.white)),
//                         style: ElevatedButton.styleFrom(
//                           backgroundColor: Colors.green,
//                           shape: RoundedRectangleBorder(
//                             borderRadius: BorderRadius.circular(12),
//                           ),
//                           padding: EdgeInsets.symmetric(horizontal: 24, vertical: 14),
//                           textStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
//                           elevation: 4,
//                         ),
//                       )
//
//                     ],
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget genderOption(String label, String image, Color color) {
//     final bool isSelected = selectedGender == label;
//
//     return GestureDetector(
//       onTap: () => setState(() => selectedGender = label),
//       child: Container(
//         width: 120,
//         padding: EdgeInsets.all(10),
//         decoration: BoxDecoration(
//           border: Border.all(
//             color: isSelected ? color : Colors.grey.shade400,
//             width: isSelected ? 3 : 1.5,  // thinner border
//           ),
//           borderRadius: BorderRadius.circular(100),
//           color: isSelected ? color.withOpacity(0.1) : Colors.transparent, // subtle background
//         ),
//         child: Column(
//           children: [
//             Image.asset(image, height: 70),
//             SizedBox(height: 8),
//             Text(
//               label,
//               style: TextStyle(
//                 color: isSelected ? color : Theme.of(context).primaryColor,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//
//   uploadProfile() async {
//     print("inside upload profile");
//     try {
//       if (profileImage != null) {
//         print("photoProofImage.toString()");
//         print(profileImage.toString());
//         print("afterPhotoProofPath.toString()");
//         print(afterprofileImagePath.toString());
//
//         EasyLoading.show(status: 'Uploading...');
//
//         afterprofileImagePath =
//             await Services.uploadImageChild(profileImage!.path) ?? "";
//
//         EasyLoading.dismiss();
//
//         if (afterprofileImagePath.isNotEmpty) {
//           EasyLoading.showSuccess("Profile uploaded successfully!");
//         } else {
//           EasyLoading.showError("Upload failed");
//         }
//       }
//     } catch (e) {
//       EasyLoading.dismiss();
//       EasyLoading.showError("Unable to Upload");
//     }
//   }
//   void _handleUpdate() async {
//     setState(() => _isSaving = true);
//     EasyLoading.show(status: 'Please wait...');
//     await _checkUsernameAvailability();
//
//     if (_formKey.currentState!.validate() && isUsernameAvailable) {
//       _saveChanges();
//     } else {
//       EasyLoading.dismiss();
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text("Please fill all required fields and ensure username is unique")),
//       );
//     }
//
//     setState(() => _isSaving = false);
//   }
//   void _saveChanges() async {
//     try {
//       if (afterprofileImagePath.isEmpty || profileImage != null) {
//         EasyLoading.show(status: 'Uploading profile image...');
//         await uploadProfile();
//       }
//
//       Object input = {
//         "id": widget.profileDetails["_id"],
//         "username": _usernameController.text,
//         "name": _nameController.text,
//         "bio": _bioController.text,
//         "dateofBirth": _selectedDate != null
//             ? "${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2,'0')}-${_selectedDate!.day.toString().padLeft(2,'0')}"
//             : null,
//         // "age": _ageController.text,
//         "gender": selectedGender,
//         "height": _heightController.text,
//         "weight": _weightController.text,
//         "bmi": _bmiController.text,
//         "image": afterprofileImagePath,
//       };
//
//       Map<String, dynamic> response = await Services.updateChild(input);
//
//       if (response.isNotEmpty && response["data"] != {}) {
//         EasyLoading.showSuccess("Profile Updated");
//         Get.offAll(
//               () => BottomNavigation(
//             index: 5,
//             tab: 5,
//             age: int.parse(_ageController.text),
//             gender: selectedGender ?? "",
//             bmi: _bmiController.text,
//             childId: widget.profileDetails["_id"],
//           ),
//           transition: Transition.rightToLeft,
//           duration: Duration(milliseconds: 400),
//         );
//       } else {
//         EasyLoading.showError("Something Went Wrong");
//       }
//     } catch (e, stacktrace) {
//       EasyLoading.showError("Something went wrong");
//       print("Error: $e \nStacktrace: $stacktrace");
//     }
//   }
//
//
// }


import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:image_picker/image_picker.dart' as picker;
import 'package:intl/intl.dart';
import 'package:path/path.dart' as path;
import '../BottomNavigation/BottomNavigation.dart';
import '../Services/Services.dart';
import '../UI/AddChild.dart';

class EditProfileScreen extends StatefulWidget {
  final Map<String, dynamic> profileDetails;

  EditProfileScreen({required this.profileDetails});

  @override
  _EditProfileScreenState createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  String originalUsername = "";
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _usernameController;
  late TextEditingController _nameController;
  late TextEditingController _ageController;
  late TextEditingController _heightController;
  late TextEditingController _weightController;
  late TextEditingController _bmiController;
  late TextEditingController _dobController;
  late TextEditingController _bioController;
  bool _isSaving = false;
  Timer? _debounceTimer;
  bool _isButtonDisabled = false;


  String? selectedGender;
  final picker.ImagePicker _picker = picker.ImagePicker();

  ///------------------------- for profile ----------------------///
  File? profileImage;
  String afterprofileImagePath = "";
  String profileimageproof = "";
  bool isUsernameAvailable = true; // Initially assume the username is available
  String? usernameError; // To store error message for the username field
  bool isCheckingUsername = false; //
  DateTime? _selectedDate;
  String formatDisplayDate(String date) {
    final dt = DateTime.tryParse(date);
    if (dt == null) return '';
    return "${dt.day.toString().padLeft(2,'0')}/${dt.month.toString().padLeft(2,'0')}/${dt.year}";
  }

  @override
  void initState() {
    super.initState();
    _usernameController =
        TextEditingController(text: widget.profileDetails["username"] ?? '');
    originalUsername = widget.profileDetails["username"];
    _nameController =
        TextEditingController(text: widget.profileDetails["name"] ?? "");
    _bioController = TextEditingController(
        text: widget.profileDetails["bio"] ?? '');
    _dobController = TextEditingController(
      text: widget.profileDetails["dateofBirth"] != null
          ? formatDisplayDate(widget.profileDetails["dateofBirth"])
          : '',
    );
    _ageController = TextEditingController(
        text: widget.profileDetails["age"].toString() ?? "");
    _heightController =
        TextEditingController(text: widget.profileDetails["height"] ?? "");
    _weightController =
        TextEditingController(text: widget.profileDetails["weight"] ?? "");
    _bmiController =
        TextEditingController(text: widget.profileDetails["bmi"] ?? "");
    selectedGender = widget.profileDetails["gender"] ?? "";
    _heightController.addListener(calculateBMI);
    _weightController.addListener(calculateBMI);
    _usernameController.addListener(_checkUsernameAvailability);
    if (widget.profileDetails["dateofBirth"] != null &&
        widget.profileDetails["dateofBirth"].toString().isNotEmpty) {
      try {
        DateTime existingDob =
        DateTime.parse(widget.profileDetails["dateofBirth"].toString());

        _selectedDate = existingDob;

        // Format date as yyyy-MM-dd
        _dobController.text =
        "${existingDob.day.toString().padLeft(2, '0')}-${existingDob.month.toString().padLeft(2, '0')}-${existingDob.year}";
      } catch (e) {
        print("Error parsing date: $e");
        _dobController.text = ''; // fallback if parsing fails
      }
    } else {
      _dobController.text = ''; // handle null/empty case
    }
    String? apiGender = widget.profileDetails["gender"];

    if (apiGender != null) {
      String normalized = apiGender.toLowerCase();

      if  (["female", "woman", "women", "girl"].contains(normalized)) {
        selectedGender = "Female";
      }  else if(["male", "man", "men", "boy"].contains(normalized)) {
        selectedGender = "Male"; // match your genderOption label
      }else {
        selectedGender = ""; // no match, keep empty
      }
    }

  }
  void _debouncedUpdate() {
    if (_isButtonDisabled) return;

    setState(() => _isButtonDisabled = true);

    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();


    _debounceTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _isButtonDisabled = false);
      }
    });

    _handleUpdate();
  }
  Future<void> _checkUsernameAvailability() async {
    final username = _usernameController.text.trim().toLowerCase();

    // Skip checking if username is same as original
    if (username == originalUsername) {
      setState(() {
        isUsernameAvailable = true;
        usernameError = null;
      });
      return;
    }

    setState(() {
      isCheckingUsername = true;
      usernameError = null;
    });

    try {
      final response = await Services.checkUniqueUsername(username);
      setState(() {
        isCheckingUsername = false;
        if (response["success"] == true) {
          isUsernameAvailable = true;
          usernameError = null;
        } else {
          isUsernameAvailable = false;
          usernameError =
              response["message"] ?? "Username is already taken";
        }
      });
    } catch (e) {
      setState(() {
        isCheckingUsername = false;
        isUsernameAvailable = false;
        usernameError = "Error checking username availability";
      });
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      initialEntryMode: DatePickerEntryMode.calendarOnly, // This disables the input mode
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: ColorScheme.light(
              primary: Colors.blueGrey,
              onPrimary: Colors.white,
            ),
            dialogBackgroundColor: Colors.white,
            // This hides the input mode toggle button
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: Colors.black,
              ),
            ),
          ),
          child: MediaQuery(
            // Remove the input toggle by filtering it out
            data: MediaQuery.of(context).copyWith(
              alwaysUse24HourFormat: true,
            ),
            child: Stack(
              children: [
                child!,
                // This overlay hides the input toggle button
                Positioned(
                  top: 16,
                  right: 16,
                  child: Container(
                    width: 40,
                    height: 40,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _dobController.text = "${picked.day.toString().padLeft(2, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.year}";
      });
    }
  }
  Future<void> refresh() async {
    try {
      await Future.delayed(const Duration(seconds: 1));
      setState(() {
        _usernameController = TextEditingController(
            text: widget.profileDetails["username"]?.toString() ?? "");
        _nameController = TextEditingController(
            text: widget.profileDetails["name"]?.toString() ?? "");
        _dobController = TextEditingController(
          text: widget.profileDetails["dateofBirth"] != null
              ? formatDisplayDate(widget.profileDetails["dateofBirth"])
              : '',
        );
        // _ageController = TextEditingController(
        //     text: widget.profileDetails["age"]?.toString() ?? "");
        _heightController = TextEditingController(
            text: widget.profileDetails["height"]?.toString() ?? "");
        _weightController = TextEditingController(
            text: widget.profileDetails["weight"]?.toString() ?? "");
        _bmiController = TextEditingController(
            text: widget.profileDetails["bmi"]?.toString() ?? "");
        _bioController = TextEditingController(
            text: widget.profileDetails["bio"]?.toString() ?? "");
        selectedGender = widget.profileDetails["gender"]?.toString() ?? "";
        isUsernameAvailable = true;
        usernameError = null;
      });
      _heightController.addListener(calculateBMI);
      _weightController.addListener(calculateBMI);
      _usernameController.addListener(_checkUsernameAvailability);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error refreshing data: $e")),
      );
    }
  }

  ///Upload Image
  void imageSelection(String from) {
    showModalBottomSheet(
      isDismissible: false,
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      backgroundColor: Colors.black,
      builder: (BuildContext bc) {
        return SafeArea(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Choose an Option',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: Icon(Icons.photo_library, color: Colors.white),
                  title: Text(
                    'Photo Library',
                    style: TextStyle(color: Colors.white, fontSize: 18),
                  ),
                  tileColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onTap: () {
                    _fileFromGallery(from);
                    Get.back();
                  },
                ),
                const SizedBox(height: 10),
                // Camera
                ListTile(
                  leading: Icon(Icons.photo_camera, color: Colors.white),
                  title: Text(
                    'Camera',
                    style: TextStyle(color: Colors.white, fontSize: 18),
                  ),
                  tileColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  onTap: () {
                    _imgFromCamera(from);
                    Get.back();
                  },
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => Get.back(),
                  child: Text(
                    'Cancel',
                    style: TextStyle(color: Theme.of(context).primaryColor),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  _fileFromGallery(String from) async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'pdf'],
    );
    if (result != null) {
      File file = File(result.files.single.path!);
      _handleFileSelection(file, from);
    }
  }

  _imgFromCamera(String from) async {
    picker.XFile? image = await _picker.pickImage(
        source: picker.ImageSource.camera, imageQuality: 100);
    _handleImageSelection(image, from);
  }

  _handleFileSelection(File file, String from) {
    final fileExtension = path.extension(file.path).toLowerCase();
    final allowedExtensions = ['.jpg', '.jpeg', '.pdf'];

    if (allowedExtensions.contains(fileExtension)) {
      setState(() {
        if (from == "Aadhaar") {
          // setState(() {
          //   aadhaarImage = file;
          //   aadhaarimageproof = file.path.toString().split('/')[7];
          // });
        } else if (from == "Photo") {
          setState(() {
            profileImage = file;
            profileimageproof = file.path.toString().split('/')[7];
          });
        }
      });
    } else {
      EasyLoading.showInfo(
          "Unsupported file format. Only jpg, jpeg, and pdf are allowed.");
    }

    if (mounted) setState(() {});
  }

  void _handleImageSelection(picker.XFile? image, String from) {
    if (image?.path != null) {
      final fileExtension = path.extension(image!.path).toLowerCase();
      final allowedExtensions = ['.jpg', '.jpeg', '.pdf'];

      if (allowedExtensions.contains(fileExtension)) {
        setState(() {
          if (from == "Aadhaar") {
            // setState(() {
            //   aadhaarImage = File(image!.path);
            //   aadhaarimageproof = image.name;
            // });
          } else if (from == "Photo") {
            setState(() {
              profileImage = File(image!.path);
              profileimageproof = image.name;
            });
          }
        });
      } else {
        EasyLoading.showInfo(
            "Unsupported file format. Only jpg, jpeg, and pdf are allowed.");
      }
    }
    if (mounted) setState(() {});
  }

  void calculateBMI() {
    double height = double.tryParse(_heightController.text) ?? 0;
    double weight = double.tryParse(_weightController.text) ?? 0;

    if (height > 0 && weight > 0) {
      double heightInMeters = height / 100; // Convert cm to meters
      double bmi = weight / (heightInMeters * heightInMeters);
      _bmiController.text =
          bmi.toStringAsFixed(2); // Set BMI value with 2 decimal places
    } else {
      _bmiController.text = "";
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _usernameController.removeListener(_checkUsernameAvailability);
    _usernameController.dispose();
    _nameController.dispose();
    _ageController.dispose();
    _dobController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _bmiController.dispose();
    _bioController.dispose(); //
    super.dispose();
  }

  Widget buildTextField(
      String labelText, String hint, TextEditingController controller,
      {bool isNumber = false, bool readOnly = false, bool isDate = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: 10),
        TextFormField(
          style: TextStyle(color: Theme.of(context).primaryColor, fontSize: 14),
          controller: controller,
          readOnly: readOnly || isDate, // Make date fields read-only
          decoration: InputDecoration(
            label: Text(labelText),
            labelStyle: TextStyle(color: Theme.of(context).primaryColor),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            errorText: controller == _usernameController ? usernameError : null,
            suffixIcon: controller == _usernameController
                ? (controller.text.length < 3
                ? null
                : isCheckingUsername
                ? Padding(
              padding: EdgeInsets.all(12.0),
              child: SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.deepPurple,
                ),
              ),
            )
                : (isUsernameAvailable
                ? Icon(Icons.check_circle, color: Colors.green)
                : Icon(Icons.cancel, color: Colors.red)))
                : isDate
                ? IconButton(
              icon: Icon(Icons.calendar_today,
                  color: Theme.of(context).primaryColor),
              onPressed: () => _selectDate(context),
            )
                : null,
          ),
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          inputFormatters: isNumber
              ? [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(2),
            MaxNumberInputFormatter(17),
          ]
              : controller == _usernameController
              ? [
            FilteringTextInputFormatter.allow(RegExp(r'[a-z0-9._]')),
            LowerCaseTextFormatter(),
            LengthLimitingTextInputFormatter(30),
          ]
              : [],
          validator: (value) {
            if (controller == _usernameController) {
              if (value == null || value.trim().isEmpty) {
                return "Username cannot be empty";
              }
              final username = value.toLowerCase();
              if (!RegExp(r'^[a-z0-9._]{3,30}$').hasMatch(username)) {
                return "Only lowercase letters, numbers, . and _ allowed, 3–30 chars";
              }
              if (!isUsernameAvailable) {
                return usernameError ?? "Username is already taken";
              }
            } else if (controller == _dobController) {
              if (value == null || value.isEmpty) {
                return "Please select date of birth";
              }
            } else if (controller == _nameController) {
              if (value == null || value.trim().isEmpty) {
                return "Please enter a valid name";
              }
            }
            return null;
          },
          onTap: isDate ? () => _selectDate(context) : null,
        ),
        SizedBox(height: 10),
      ],
    );
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text("Edit Profile",
            style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).primaryColor)),
        leading: IconButton(
          icon:
          Icon(Icons.arrow_back_ios, color: Theme.of(context).primaryColor),
          onPressed: () => Get.back(),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: refresh,
          child: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            physics: AlwaysScrollableScrollPhysics(),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      Container(
                        height: 150,
                        width: 150,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border:
                          Border.all(color: Colors.grey.shade400, width: 2),
                          boxShadow: [
                            // BoxShadow(
                            //   color: Colors.black12,
                            //   blurRadius: 8,
                            //   offset: Offset(0, 4),
                            // ),
                          ],
                          image: DecorationImage(
                            fit: BoxFit.cover,
                            image: profileImage != null
                                ? FileImage(profileImage!)
                                : (widget.profileDetails["image"] != null
                                ? NetworkImage(Services.baseURL +
                                widget.profileDetails["image"])
                                : AssetImage("assets/profile.png"))
                            as ImageProvider,
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 8,
                        right: 8,
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              imageSelection("Photo");
                            });
                          },
                          child: Container(
                            padding: EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey),
                              color: Theme.of(context).primaryColor,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                            child: Icon(CupertinoIcons.pencil_outline, size: 20, color:Theme.of(context).scaffoldBackgroundColor),
                          ),
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 30),

                  // Text Fields
                  buildTextField("Username", "Unique name", _usernameController),
                  buildTextField("Name", "Enter name", _nameController),
                  buildTextField("Date of Birth", "Select Date of Birth", _dobController,
                    isDate: true,),
                  // buildTextField("Age", "Enter Age", _ageController,
                  //     isNumber: true),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Bio",
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).primaryColor)),
                      SizedBox(height: 8),
                      TextFormField(
                        controller: _bioController,
                        maxLines: 3,
                        maxLength: 250,
                        decoration: InputDecoration(
                          hintText: "Tell us about yourself...",
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        style: TextStyle(
                            color: Theme.of(context).primaryColor,
                            fontSize: 14),
                      ),
                    ],
                  ),
                  SizedBox(height: 10),

                  // Gender Selection
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text("Gender",
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      genderOption("Male", "assets/boyhead.png", Color(0xFF06A357),),
                      SizedBox(width: 20),
                      genderOption("Female", "assets/girlhead.png",Color(0xFF06A357)),
                    ],
                  ),
                  SizedBox(height: 20),

                  buildTextField(
                      "Height (cm)", "Enter Height", _heightController),
                  buildTextField(
                      "Weight (kg)", "Enter Weight", _weightController),
                  buildTextField("BMI", "", _bmiController, readOnly: true),
                  SizedBox(height: 50),

                  // Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => Navigator.pop(context),
                        // icon: Icon(Icons.close, color: Colors.red),
                        label:
                        Text("Cancel", style: TextStyle(color: Colors.red)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                          side: BorderSide(color: Colors.red),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding:
                          EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          textStyle: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w500),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: _isButtonDisabled || _isSaving ? null : _debouncedUpdate,
                        label: _isSaving
                            ? SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                            : Text("Update", style: TextStyle(color: Colors.white)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                          textStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                          elevation: 4,
                        ),
                      )

                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget genderOption(String label, String image, Color color) {
    final bool isSelected = selectedGender == label;

    return GestureDetector(
      onTap: () => setState(() => selectedGender = label),
      child: Container(
        width: 120,
        padding: EdgeInsets.all(10),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade400,
            width: isSelected ? 3 : 1.5,  // thinner border
          ),
          borderRadius: BorderRadius.circular(100),
          color: isSelected ? color.withOpacity(0.1) : Colors.transparent, // subtle background
        ),
        child: Column(
          children: [
            Image.asset(image, height: 70),
            SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? color : Theme.of(context).primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }


  uploadProfile() async {
    print("inside upload profile");
    try {
      if (profileImage != null) {
        print("photoProofImage.toString()");
        print(profileImage.toString());
        print("afterPhotoProofPath.toString()");
        print(afterprofileImagePath.toString());

        EasyLoading.show(status: 'Uploading...');

        afterprofileImagePath =
            await Services.uploadImageChild(profileImage!.path) ?? "";

        EasyLoading.dismiss();

        if (afterprofileImagePath.isNotEmpty) {
          EasyLoading.showSuccess("Profile uploaded successfully!");
        } else {
          EasyLoading.showError("Upload failed");
        }
      }
    } catch (e) {
      EasyLoading.dismiss();
      EasyLoading.showError("Unable to Upload");
    }
  }
  void _handleUpdate() async {
    setState(() => _isSaving = true);
    EasyLoading.show(status: 'Please wait...');
    await _checkUsernameAvailability();

    if (_formKey.currentState!.validate() && isUsernameAvailable) {
      _saveChanges();
    } else {
      EasyLoading.dismiss();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Please fill all required fields and ensure username is unique")),
      );
    }

    setState(() => _isSaving = false);
  }
  void _saveChanges() async {
    try {
      if (afterprofileImagePath.isEmpty || profileImage != null) {
        EasyLoading.show(status: 'Uploading profile image...');
        await uploadProfile();
      }

      Object input = {
        "id": widget.profileDetails["_id"],
        "username": _usernameController.text,
        "name": _nameController.text,
        "bio": _bioController.text,
        "dateofBirth": _selectedDate != null
            ? "${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2,'0')}-${_selectedDate!.day.toString().padLeft(2,'0')}"
            : null,
        // "age": _ageController.text,
        "gender": selectedGender,
        "height": _heightController.text,
        "weight": _weightController.text,
        "bmi": _bmiController.text,
        "image": afterprofileImagePath,
      };

      Map<String, dynamic> response = await Services.updateChild(input);

      if (response.isNotEmpty && response["data"] != {}) {
        EasyLoading.showSuccess("Profile Updated");
        Get.offAll(
              () => BottomNavigation(
            index: 5,
            tab: 5,
            age: int.parse(_ageController.text),
            gender: selectedGender ?? "",
            bmi: _bmiController.text,
            childId: widget.profileDetails["_id"],
          ),
          transition: Transition.rightToLeft,
          duration: Duration(milliseconds: 400),
        );
      } else {
        EasyLoading.showError("Something Went Wrong");
      }
    } catch (e, stacktrace) {
      EasyLoading.showError("Something went wrong");
      print("Error: $e \nStacktrace: $stacktrace");
    }
  }


}
