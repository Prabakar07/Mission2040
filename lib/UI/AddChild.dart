
import 'dart:async';
import 'dart:ui' as ui;
import 'package:dietplanner/Services/Services.dart';
import 'package:dietplanner/UI/ProfileSelection.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';

class AddChildPage1 extends StatefulWidget {

  final String? name;
  final bool? isMyself;
  final bool? isChild;
  const AddChildPage1(
      {super.key, this.name, this.isMyself = false, this.isChild = false});
  @override
  _AddChildPage1State createState() => _AddChildPage1State();
}

class _AddChildPage1State extends State<AddChildPage1> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController usernameController = TextEditingController();
  late TextEditingController nameController = TextEditingController();
  final TextEditingController ageController = TextEditingController();

  double height = 100;
  double weight = 50;
  String? selectedGender;
  bool _isSaving = false;
  bool isUsernameAvailable = false; // Initially false until checked
  String? usernameError; // To store error message for the username field
  bool isCheckingUsername = false;
  Timer? _debounceTimer;
  DateTime? _selectedDate;
  TextEditingController dobController = TextEditingController();
  /// BMI Calculation
  double calculateBMI() {
    return weight / ((height / 100) * (height / 100));
  }

  String getBMICategory(double bmi) {
    if (bmi < 18.5) return "Underweight";
    if (bmi < 24.9) return "Normal";
    if (bmi < 29.9) return "Overweight";
    return "Obese";
  }

  @override
  void initState() {
    super.initState();
    usernameController = TextEditingController();
    nameController = TextEditingController();
    usernameController.addListener(_checkUsernameAvailability);

    if (widget.name != null && widget.name!.isNotEmpty) {
      nameController.text = widget.name!;
    }
    usernameController.addListener(() {
      if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
      _debounceTimer =
          Timer(Duration(milliseconds: 500), _checkUsernameAvailability);
    });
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
        dobController.text = "${picked.day.toString().padLeft(2, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.year}";
      });
    }
  }
  Future<void> _checkUsernameAvailability() async {
    final username = usernameController.text.trim();

    if (username.isEmpty) {
      setState(() {
        isUsernameAvailable = false;
        usernameError = null;
        isCheckingUsername = false;
      });
      return;
    }

    if (username.length < 3) {
      setState(() {
        isUsernameAvailable = false;
        usernameError = "Username must be at least 3 characters";
        isCheckingUsername = false;
      });
      return;
    }

    if (!RegExp(r'^[a-z0-9._]+$').hasMatch(username)) {
      setState(() {
        isUsernameAvailable = false;
        usernameError = "Only letters, numbers, . and _ allowed";
        isCheckingUsername = false;
      });
      return;
    }

    // If all validation passes, check availability via API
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
          usernameError = response["message"] ?? "Username is already taken";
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

  @override
  void dispose() {
    _debounceTimer?.cancel();
    usernameController.removeListener(() {
      if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
      _debounceTimer =
          Timer(Duration(milliseconds: 500), _checkUsernameAvailability);
    });
    usernameController.dispose();
    nameController.dispose();
    ageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double bmi = calculateBMI();
    String bmiCategory = getBMICategory(bmi);

    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
              onPressed: () {
                Get.off(ProfileSelectionScreen());
              },
              icon: Icon(
                CupertinoIcons.back,
                size: 20,
                color: Colors.white,
              )),
          title: Text("Add Your Details",
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          backgroundColor: Colors.black,
          centerTitle: true,
          elevation: 5,
          // shadowColor: Colors.black26,
        ),
        body: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    // Theme.of(context).scaffoldBackgroundColor.withOpacity(0.5),
                    // Theme.of(context).scaffoldBackgroundColor.withOpacity(0.5),
                    Colors.black,
                    Colors.black,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                    20, 20, 20, 100), // Add bottom padding for the fixed button
                child: Padding(
                  padding: EdgeInsets.all(10.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        _buildInputField(Icons.account_circle, "Username",
                            "Enter Username", usernameController),
                        _buildInputField(
                            Icons.person, "Name", "Enter Name", nameController),
                        _buildDateOfBirthField(),
                        SizedBox(height: 15),
                        // _buildInputField(
                        //   Icons.cake,
                        //   "Age",
                        //   "Enter Age",
                        //   ageController,
                        //   isNumber: true,
                        // ),
                        Row(
                          children: [
                            Text("Select Gender",
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white)),
                            Text("*", style: TextStyle(color: Colors.red, fontSize: 16)),
                          ],
                        ),
                        SizedBox(height: 5),
                        _buildGenderSelection(),
                        SizedBox(height: 15),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Column(
                              children: [
                                Row(
                                  children: [
                                    Text("Height (cm)",
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold)),
                                    Text("*", style: TextStyle(color: Colors.red, fontSize: 16)),
                                  ],
                                ),
                                _buildHeightScale(),
                                Text("${height.toInt()} cm",
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold)),
                              ],
                            ),
                            SizedBox(width: 15),
                            Expanded(child: _buildToyImage()),
                          ],
                        ),
                        SizedBox(height: 15),
                        Center(
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Text("Weight (kg)",
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold)),
                                  Text("*", style: TextStyle(color: Colors.red, fontSize: 16)),
                                ],
                              ),
                              _buildWeightSlider(),
                              Text("${weight.toInt()} kg",
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                        SizedBox(height: 15),
                        _buildBMICard(bmi, bmiCategory),
                        SizedBox(height: 15),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 20,
              left: 20,
              right: 20,
              child: _buildSaveButton(bmi, bmiCategory),
            ),
          ],
        ),
      ),
    );
  }
  Widget _buildDateOfBirthField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text("Date of Birth",
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white)),
            Text("*", style: TextStyle(color: Colors.red, fontSize: 16)),
          ],
        ),
        SizedBox(height: 8),
        TextFormField(
          controller: dobController,
          style: TextStyle(color: Colors.white, fontSize: 14),
          readOnly: true,
          decoration: InputDecoration(
            filled: true,
            hintText: "Select Date of Birth",
            fillColor: Colors.blueGrey.shade400.withOpacity(0.3),
            hintStyle: TextStyle(color: Colors.white54),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none),
            suffixIcon: Icon(Icons.calendar_today, color: Colors.blueGrey),
            contentPadding: EdgeInsets.symmetric(horizontal: 15, vertical: 15),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please select date of birth';
            }
            return null;
          },
          onTap: () => _selectDate(context),
        ),
      ],
    );
  }
  /// **Input Field with Icon**
  /// **Input Field with Icon**
  Widget _buildInputField(IconData icon, String label, String hint,
      TextEditingController controller,
      {bool isNumber = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            SizedBox(width: 8),
            Text(label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                )),
            Text("*", style: TextStyle(color: Colors.red, fontSize: 16)),
          ],
        ),
        SizedBox(height: 10),
        TextFormField(
          style: TextStyle(color: Colors.white, fontSize: 14),
          controller: controller,
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.blueGrey.shade400.withOpacity(0.3),
            hintText: hint,
            hintStyle: TextStyle(color: Colors.white54),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none),
            errorText: controller == usernameController ? usernameError : null,
            suffixIcon: controller == usernameController
                ? isCheckingUsername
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
                : usernameController.text.isNotEmpty
                ? (isUsernameAvailable
                ? Icon(Icons.check_circle, color: Colors.green)
                : Icon(Icons.cancel, color: Colors.red))
                : null
                :null,
          ),
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          inputFormatters: isNumber
              ? [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(2),
            widget.isChild == true
                ? MaxNumberInputFormatter(17)
                : MaxNumberInputFormatter(75)
          ]
              : controller == usernameController
              ? [
            // Instagram username rules: lowercase letters, numbers, periods, underscores
            FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9._]')),
            // Convert to lowercase automatically
            LowerCaseTextFormatter(),
            // Length limits: min 3, max 30
            LengthLimitingTextInputFormatter(30),
          ]
              : [],
          validator: (value) {
            if (controller == usernameController) {
              var username = value?.trim() ?? '';

              // Don't validate if field is empty
              if (username.isEmpty) {
                return "Username cannot be empty";
              }

              // Lowercase conversion (Instagram treats usernames as lowercase)
              username = username.toLowerCase();

              // Length check
              if (username.length < 3 || username.length > 30) {
                return "Username must be 3–30 characters long";
              }

              // Allowed characters
              if (!RegExp(r'^[a-z0-9._]+$').hasMatch(username)) {
                return "Only letters, numbers, . and _ allowed";
              }
              if (!isUsernameAvailable) {
                return usernameError ?? "Username is already taken";
              }
            } else if (controller == nameController) {
              if (value == null || value.trim().isEmpty) {
                return "Please enter a valid name";
              }
            } else if (controller == dobController) {
              if (value == null ||
                  value.trim().isEmpty ||
                  int.tryParse(value) == null ||
                  int.parse(value) == 0) {
                return "Please enter a valid Date of Birth";
              }
            }
            return null;
          },
        ),
        SizedBox(height: 10),
      ],
    );
  }
  /// **Gender Selection**
  Widget _buildGenderSelection() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _genderCard(
          widget.isChild == true ? "Boy" : "Male",
          widget.isChild == true
              ? "assets/boyhead.png"
              : "assets/menhead.png",
          Color(0xFF06A357),),
        SizedBox(width: 20),
        _genderCard(
          widget.isChild == true ? "Girl" : "Female",
          widget.isChild == true
              ? "assets/girlhead.png"
              : "assets/womenhead.png",
          Color(0xFF06A357),),
      ],
    );
  }

  Widget _genderCard(String gender, String path, Color color) {
    return GestureDetector(
      onTap: () => setState(() => selectedGender = gender),
      child: Card(
        elevation: selectedGender == gender ? 9 : 2,
        // color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(100),
          side: BorderSide(
              color: selectedGender == gender ? color : Colors.grey, width: 9),
        ),
        child: Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(50),
            // border: Border.all(color: color, width: 2)
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(path, height: 50),
              SizedBox(height: 5),
              Text(gender,
                  style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.bold, color: color)),
            ],
          ),
        ),
      ),
    );
  }

  /// **Height Scale**
  Widget _buildHeightScale() {
    return RotatedBox(
      quarterTurns: -1,
      child: Slider(
        value: height,
        min: 50,
        max: 200,
        activeColor: Color(0xFF06A357),
        onChanged: (value) => setState(() => height = value),
      ),
    );
  }

  /// **Weight Slider**
  Widget _buildWeightSlider() {
    return Slider(
      value: weight,
      min: 10,
      max: 150,
      activeColor: Color(0xFF06A357),
      onChanged: (value) => setState(() => weight = value),
    );
  }

  /// **BMI Card**
  Widget _buildBMICard(double bmi, String category) {
    return Container(
      height: 60,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.blueGrey.shade400.withOpacity(0.1),
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 10,
              offset: Offset(4, 4))
        ],
      ),
      child: Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text("BMI: ${bmi.toStringAsFixed(1)}",
                style: TextStyle(
                    color: Colors.yellow.shade600,
                    fontSize: 19,
                    fontWeight: FontWeight.bold)),
            SizedBox(
              width: 10,
            ),
            Text("Category: $category",
                style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: _getBMIColor(bmi))),
          ],
        ),
      ),
    );
  }

  /// **Get BMI Color**
  Color _getBMIColor(double bmi) {
    if (bmi < 18.5) {
      return Colors.orange;
    } else if (bmi < 24.9) {
      return Colors.green;
    } else if (bmi < 29.9) {
      return Colors.orangeAccent;
    } else {
      return Colors.red;
    }
  }


  Widget _buildSaveButton(double bmi, String category) {
    return GestureDetector(
      onTap: () async {
        if (_isSaving) return; // 🚫 Prevent multiple clicks
        _isSaving = true;

        // Show loading immediately when button is tapped
        EasyLoading.show(status: 'Saving...');

        try {
          await _checkUsernameAvailability();

          if (_formKey.currentState!.validate() && isUsernameAvailable && selectedGender != null) {
            Map<String, dynamic> childData = {
              "username": usernameController.text.trim(),
              "name": nameController.text.trim(),
              "dateofBirth":
              "${_selectedDate!.year}-${_selectedDate!.month.toString().padLeft(2, '0')}-${_selectedDate!.day.toString().padLeft(2, '0')}",
              "gender": selectedGender,
              "weight": weight.toStringAsFixed(0),
              "bmi": bmi.toStringAsFixed(1),
              "userid": Services.pref.getString("parentId"),
              "height": height.toStringAsFixed(0),
              "isMyself": widget.isMyself
            };
            print("Sending child data: $childData");

            Map<String, dynamic> apiResponse = await Services.insertChild(childData);

            EasyLoading.dismiss(); // Dismiss loading after API response

            if (apiResponse.isNotEmpty &&
                apiResponse.containsKey("success") &&
                apiResponse["success"] == false) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("Child data already exists!"),
                  backgroundColor: Colors.red,
                  duration: Duration(seconds: 2),
                ),
              );
            } else if (apiResponse.isNotEmpty &&
                apiResponse.containsKey("message") &&
                apiResponse.containsKey("data")) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                      apiResponse["message"] ?? "Child data saved successfully!"),
                  backgroundColor: Colors.green,
                  duration: Duration(seconds: 2),
                ),
              );
              Future.delayed(Duration(milliseconds: 500), () {
                Get.off(ProfileSelectionScreen());
              });
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("Something went wrong! Please try again."),
                  backgroundColor: Colors.red,
                  duration: Duration(seconds: 2),
                ),
              );
            }
          } else {
            EasyLoading.dismiss(); // Dismiss if validation fails
            String errorMessage = "Please fill all required fields";

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(errorMessage),
                backgroundColor: Colors.red,
                duration: Duration(seconds: 2),
              ),
            );
          }
        } catch (e) {
          EasyLoading.dismiss(); // Dismiss on error
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Error occurred! Please try again."),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 2),
            ),
          );
        } finally {
          _isSaving = false; // ✅ Allow next click after process finishes
        }
      },
      child: Center(
        child: Container(
          height: 50,
          width: 150,
          decoration: BoxDecoration(
            color: Colors.blueGrey.shade400,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Center(
            child: Text(
              "SUBMIT",
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }



  /// Toy Image (Changes based on Gender & Height)
  // Widget _buildToyImage() {
  //   late String toyImage;
  //   if (widget.isChild == true) {
  //     toyImage =
  //     selectedGender == "Boy" ? "assets/boy1.png" : "assets/girl_phenomenon.png";
  //   } else {
  //     toyImage =
  //     selectedGender == "Male" ? "assets/men1.png" : "assets/girl_phenomenon.png";
  //   }
  //
  //   // Debugging - Check if height and weight are updating
  //   print("Height: $height, Weight: $weight");
  //
  //   // Dynamic scaling based on height and weight
  //   double toyHeight = (height * 1.5).clamp(100, 300); // Increased factor
  //   double toyWidth = (weight * 2).clamp(10, 250); // Increased factor
  //
  //   return AnimatedContainer(
  //     duration: const Duration(milliseconds: 500),
  //     curve: Curves.easeInOut,
  //     height: toyHeight,
  //     width: toyWidth,
  //     child: Image.asset(toyImage, fit: BoxFit.fill),
  //   );
  // }
  // String _getBodyImage({
  //   required bool isChild,
  //   required String? gender,
  //   required double height,
  //   required double weight,
  // }) {
  //   if (gender == null) {
  //     return "assets/women_short_lean.png"; // fallback
  //   }
  //
  //   // Normalize gender into "men" or "women"
  //   String normalizedGender;
  //   String g = gender.toLowerCase();
  //
  //   if (g.contains("female") || g.contains("woman") || g.contains("girl")) {
  //     normalizedGender = "women";
  //   } else if (g.contains("male") || g.contains("man") || g.contains("boy")) {
  //     normalizedGender = "men";
  //   } else {
  //     normalizedGender = "women"; // default fallback
  //   }
  //
  //
  //   // Height categorization
  //   String heightCategory;
  //   if (isChild) {
  //     if (height < 110) {
  //       heightCategory = "short";
  //     } else if (height < 140) {
  //       heightCategory = "medium";
  //     } else {
  //       heightCategory = "tall";
  //     }
  //   } else {
  //     if (height < 150) {
  //       heightCategory = "short";
  //     } else if (height < 175) {
  //       heightCategory = "medium";
  //     } else {
  //       heightCategory = "tall";
  //     }
  //   }
  //
  //   // Weight categorization
  //   String weightCategory;
  //   if (isChild) {
  //     if (weight < 20) {
  //       weightCategory = "lean";
  //     } else if (weight < 35) {
  //       weightCategory = "fit";
  //     } else {
  //       weightCategory = "fat";
  //     }
  //   } else {
  //     if (weight < 50) {
  //       weightCategory = "lean";
  //     } else if (weight <= 80) {
  //       weightCategory = "fit";
  //     } else {
  //       weightCategory = "fat";
  //     }
  //   }
  //
  //   // Final asset path
  //   return "assets/${normalizedGender}_${heightCategory}_${weightCategory}.png";
  // }

  String _getBodyImage({
    required bool isChild,
    required String? gender,
    required double height,
    required double weight,
  }) {
    if (gender == null) {
      return "assets/women_short_lean.png"; // fallback
    }

    // Normalize gender
    String normalizedGender;
    String g = gender.toLowerCase();
    if (g.contains("female") || g.contains("woman") || g.contains("girl")) {
      normalizedGender = "women";
    } else if (g.contains("male") || g.contains("man") || g.contains("boy")) {
      normalizedGender = "men";
    } else {
      normalizedGender = "women"; // default fallback
    }

    // Height category
    String heightCategory;
    if (isChild) {
      if (height < 110) {
        heightCategory = "short";
      } else if (height < 140) {
        heightCategory = "medium";
      } else {
        heightCategory = "tall";
      }
    } else {
      if (height < 150) {
        heightCategory = "short";
      } else if (height < 175) {
        heightCategory = "medium";
      } else {
        heightCategory = "tall";
      }
    }

    // BMI-based weight category
    double bmi = calculateBMI();
    String weightCategory;
    if (bmi < 18.5) {
      weightCategory = "lean";
    } else if (bmi < 24.9) {
      weightCategory = "fit";
    } else {
      weightCategory = "fat";
    }

    // Final path
    return "assets/${normalizedGender}_${heightCategory}_${weightCategory}.png";
  }





  Widget _buildToyImage() {
    String toyImage = _getBodyImage(
      isChild: widget.isChild == true,
      gender: selectedGender ?? "women",
      height: height,
      weight: weight,
    );

    double toyHeight = (height * 1.5).clamp(100, 300);

    return AnimatedContainer(
      duration: Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      height: toyHeight,
      child: Image.asset(
        toyImage,
        color: Color(0xFF016706), // Jarvis green/blue tone
        fit: BoxFit.contain,
      ),
    );
  }




// Widget _buildToyImage() {
//   late String toyImage;
//   if (widget.isChild == true) {
//     toyImage = selectedGender == "Boy" ? "assets/boy1.png" : "assets/girl_phenomenon.png";
//   } else {
//     toyImage = selectedGender == "Male" ? "assets/men1.png" : "assets/girl_phenomenon.png";
//   }
//
//   // Base dimensions for the image (assuming these are realistic proportions)
//   const double baseHeight = 170; // cm - average height
//   const double baseWidth = 70;   // kg - average weight
//
//   // Calculate scaling factors
//   double heightScale = height / baseHeight;
//   double weightScale = weight / baseWidth;
//
//   // Apply non-linear scaling for more realistic proportions
//   // Height affects both dimensions, weight affects mostly width
//   double toyHeight = 200 * heightScale; // Base size 200
//   double toyWidth = 100 * (0.3 * heightScale + 0.7 * weightScale); // More affected by weight
//
//   // Clamp values to reasonable limits
//   toyHeight = toyHeight.clamp(100, 400);
//   toyWidth = toyWidth.clamp(50, 300);
//
//   // Maintain aspect ratio to prevent distortion
//   double aspectRatio = toyWidth / toyHeight;
//
//   // Debugging
//   print("Height: $height, Weight: $weight, Calculated Size: ${toyHeight}x$toyWidth");
//
//   return AnimatedContainer(
//     duration: const Duration(milliseconds: 500),
//     curve: Curves.easeInOut,
//     height: toyHeight,
//     width: toyWidth,
//     child: FittedBox(
//       fit: BoxFit.contain,
//       child: Image.asset(toyImage),
//     ),
//   );
// }
}
class LowerCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    return newValue.copyWith(
      text: newValue.text.toLowerCase(),
      selection: newValue.selection,
    );
  }
}


class MaxNumberInputFormatter extends TextInputFormatter {
  final int max;

  MaxNumberInputFormatter(this.max);

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.isEmpty) return newValue;

    final int? value = int.tryParse(newValue.text);
    if (value == null || value > max) {
      return oldValue; // Revert to the old value if the input exceeds max
    }
    return newValue;
  }
}
