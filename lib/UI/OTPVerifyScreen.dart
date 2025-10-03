import 'dart:async';
import 'package:dietplanner/UI/ProfileSelection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get.dart';
import 'package:pin_code_fields/pin_code_fields.dart';

import '../Services/Services.dart';
import 'MobileNumber.dart';

class OTPVerifyScreen extends StatefulWidget {
  final String OTP_Received;
  final String PhoneNumber;

  const OTPVerifyScreen({
    super.key,
    required this.OTP_Received,
    required this.PhoneNumber,
  });

  @override
  _OTPVerifyScreenState createState() => _OTPVerifyScreenState();
}

class _OTPVerifyScreenState extends State<OTPVerifyScreen> {
  late String otpReceived;
  String otpCode = "";
  int secondsRemaining = 30;
  Timer? _timer; // ✅ Timer for countdown

  @override
  void initState() {
    super.initState();
    otpReceived = widget.OTP_Received;
    startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel(); // ✅ stop timer when screen is disposed
    super.dispose();
  }

  Future<void> _checkAlreadyUser() async {
    String? PhoneNumber = widget.PhoneNumber;

    if (PhoneNumber == null || PhoneNumber.isEmpty) {
      print("Error: PhoneNumber is null or empty");
    }

    try {
      bool exists = await Services.mobileNoAlreadyExists(PhoneNumber!);
      if (exists) {
        createNewuser();
      } else {
        await Services.pref.setString("mobileno", PhoneNumber.toString());
        Get.offAll(ProfileSelectionScreen());
      }
    } catch (e) {
      Get.snackbar("Error", "Failed to check mobile number");
    }
  }

  void createNewuser() async {
    String? PhoneNumber = widget.PhoneNumber;
    try {
      var response = await Services.signUp(PhoneNumber!);
      print("Signup Response: $response");

      if (response.isNotEmpty) {
        if (response['message'] == "The user already exist") {
          EasyLoading.showError("Mobile Number Already Exists");
        } else if (response['success'] == true &&
            response['data'] != null &&
            response['data'].containsKey('userid')) {
          ScaffoldMessenger.of(Get.context!).showSnackBar(
            const SnackBar(content: Text("User Created Successfully")),
          );
          Get.offAll(ProfileSelectionScreen());
          EasyLoading.dismiss();
        } else {
          EasyLoading.showError("SignUp Failed");
        }
      } else {
        EasyLoading.showError("SignUp Failed");
      }
    } catch (e) {
      EasyLoading.showError("Error: $e");
    }
  }

  void startCountdown() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (secondsRemaining > 0) {
        setState(() {
          secondsRemaining--;
        });
      } else {
        _timer?.cancel();
      }
    });
  }

  void resendOtp() async {
    final number = widget.PhoneNumber;
    EasyLoading.show(status: "Loading...");
    final value = await Services.sendOTP(number);
    print("Resend OTP Response: $value");
    if (value.isNotEmpty) {
      EasyLoading.showSuccess("OTP Sent successfully");
      setState(() {
        otpReceived = value.toString();
        secondsRemaining = 30; // restart countdown
        _timer?.cancel();
        startCountdown();
      });
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Sending OTP to $number')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        backgroundColor: Colors.black,
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 20),
                Container(
                  height: 150,
                  decoration: const BoxDecoration(
                    color: Color(0XFF045b31),
                  ),
                  child: Row(
                    children: [
                      Image.asset(
                        'assets/missionlogo.jpg',
                        width: 160,
                        cacheHeight: 160, // pixel height
                        cacheWidth: 160,  // pixel width
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          "          Mission 2040 \nFocused Diet and Fitness!",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                    ],
                  ),
                ),
                const SizedBox(height: 40),
                const Text(
                  "Verify your mobile number",
                  style: TextStyle(
                    fontSize: 20,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      "OTP sent to ",
                      style: TextStyle(color: Colors.grey, fontSize: 16),
                    ),
                    GestureDetector(
                      onTap: () {
                        Get.offAll(NovaLoginScreen(
                          PhoneNumber: widget.PhoneNumber,
                        ));
                      },
                      child: Text(
                        "${widget.PhoneNumber}",
                        style: const TextStyle(
                          color: Color(0XFF045b31),
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    GestureDetector(
                      onTap: () {
                        Get.offAll(NovaLoginScreen(
                          PhoneNumber: widget.PhoneNumber,
                        ));
                      },
                      child: const Icon(Icons.edit,
                          size: 16, color: Color(0XFF045b31)),
                    )
                  ],
                ),
                const SizedBox(height: 24),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: PinCodeTextField(
                    appContext: context,
                    length: 6,
                    onChanged: (value) {
                      setState(() {
                        otpCode = value;
                      });
                    },
                    pinTheme: PinTheme(
                      shape: PinCodeFieldShape.box,
                      borderRadius: BorderRadius.circular(10),
                      fieldHeight: 50,
                      fieldWidth: 50,
                      activeColor: const Color(0XFF045b31).withOpacity(0.5),
                      selectedColor: const Color(0XFF045b31),
                      inactiveColor: Colors.grey,
                    ),
                    textStyle:
                    const TextStyle(color: Colors.white, fontSize: 20),
                    keyboardType: TextInputType.number,
                    cursorColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 5),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (otpCode == otpReceived) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("OTP Verified!")),
                        );
                        await _checkAlreadyUser();
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Invalid OTP")),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0XFF045b31),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      "Verify OTP",
                      style: TextStyle(fontSize: 16, color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () {
                        if (secondsRemaining == 0) {
                          resendOtp();
                        }
                      },
                      child: Text(
                        "Resend code",
                        style: TextStyle(
                          color: secondsRemaining == 0
                              ? Colors.green
                              : Colors.grey,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      secondsRemaining == 0
                          ? "Try Again "
                          : "$secondsRemaining seconds",
                      style: const TextStyle(color: Colors.grey),
                    )
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
