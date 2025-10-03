
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';

import '../Services/Services.dart';
import 'OTPVerifyScreen.dart';

class NovaLoginScreen extends StatefulWidget {
  final String PhoneNumber;
  const NovaLoginScreen({super.key, this.PhoneNumber = ""});

  @override
  State<NovaLoginScreen> createState() => _NovaLoginScreenState();
}

class _NovaLoginScreenState extends State<NovaLoginScreen> {
  final _formKeyMobile = GlobalKey<FormState>();
  final TextEditingController _phoneController = TextEditingController();
  String selectedCountryCode = '+91';
  bool isWhatsappChecked = true;

  void initState()  {
    super.initState();
    _phoneController.text = widget.PhoneNumber ?? "";
  }


  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  bool gettingOtp = false;

  Future<void> getOtp() async {
    if (gettingOtp) return; // ✅ block multiple triggers

    setState(() {
      gettingOtp = true;
    });

    final number = _phoneController.text.trim();

    if (!_formKeyMobile.currentState!.validate() || number.isEmpty) {
      setState(() => gettingOtp = false); // reset flag
      return;
    }

    EasyLoading.show(status: "Loading...");

    try {
      final value = await Services.sendOTP(number);

      if (value.isNotEmpty) {
        EasyLoading.showSuccess("OTP Sent successfully");
        Get.off(() => OTPVerifyScreen(
          OTP_Received: value.toString(),
          PhoneNumber: number.toString(),
        ));
      } else {
        EasyLoading.showError("Try Again Later");
      }
    } finally {
      setState(() => gettingOtp = false); // ✅ always reset at the end
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        backgroundColor: const Color(0xFF0E0C13),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                Container(
                  height: 150,
                  decoration: BoxDecoration(
                    // color: Color(0XFF046738)
                    color: Color(0XFF045b31)
                    // color: Colors.green.shade500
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
                const SizedBox(height: 20),
                const Text(
                  "What's your phone number?",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        border: Border.all(color: Color(0XFF045b31)),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: DropdownButton<String>(
                        value: selectedCountryCode,
                        items: const [
                          DropdownMenuItem(value: '+91', child: Text('+91')),
                        ],
                        dropdownColor: Colors.black,
                        underline: const SizedBox(),
                        style: const TextStyle(color: Colors.white),
                        onChanged: (value) {
                          setState(() {
                            selectedCountryCode = value!;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Form(
                        key: _formKeyMobile,
                        child: TextFormField(
                          controller: _phoneController,
                          style: const TextStyle(color: Colors.white),
                          keyboardType: TextInputType.phone,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(10),
                          ],
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Phone number is required';
                            } else if (value.length != 10) {
                              return 'Enter exactly 10 digits';
                            }
                            return null;
                          },
                          onChanged: (value) {
                            if(value.length ==10) _formKeyMobile.currentState?.validate();
                          },
                          decoration: InputDecoration(
                            hintText: 'Enter phone number',
                            hintStyle: const TextStyle(color: Colors.white60),
                            contentPadding:
                            const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
                            enabledBorder: OutlineInputBorder(
                              borderSide:  BorderSide(color: Color(0XFF045b31)),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderSide:  BorderSide(color: Color(0XFF045b31)),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            errorBorder: OutlineInputBorder(
                              borderSide:  BorderSide(color: Colors.red.shade500),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            focusedErrorBorder: OutlineInputBorder(
                              borderSide:  BorderSide(color: Colors.red.shade500),
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0XFF045b31),
                      // backgroundColor: Colors.green.shade500,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: getOtp,
                    child: const Text(
                      'Get OTP',
                      style: TextStyle(fontSize: 18,color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
