import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:dietplanner/UI/MobileNumber.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:mime/mime.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../Chat/SocketService.dart';
import '../GetX/GetXController.dart';

class Services {
  ///Live & Test
  static String baseURL = "http://92.205.109.210:8037/";
  static String shareUrl = "https://gtgym.in/";

  // static String baseURL = "http://92.205.109.210:8037/";
  ///Test chat
  ///  // // static String baseURL2 = "${baseURL/";
  Services._();

  static late SharedPreferences pref;
  static late FoodController controller;
  static late bool onAccept;

  static init() async {
    pref = await SharedPreferences.getInstance();
    controller = Get.put(FoodController());
  }

  static final _followCountsCache = <String, Map<String, dynamic>>{};
  static DateTime? _lastFollowCountsUpdate;

  static httpPost(String url, dynamic body) async {
    var header = {
      "Content-Type": "application/json",
      "Access-Control-Allow-Origin": "*",
    };
    print("header");
    print(header.toString());
    var res;
    if (body != null) {
      res = await Future.any([
        http.post(Uri.parse(url), headers: header, body: body),
        Future.delayed(const Duration(seconds: 5))
      ]);
    } else {
      res = await Future.any([
        http.post(Uri.parse(url), headers: header),
        Future.delayed(const Duration(seconds: 5))
      ]);
    }
    if (res == null) {
      return "{}";
    } else if (res.statusCode == 200) {
      return res.body;
    }
  }

  static httpGet(String url) async {
    final token = pref.getString("token");
    var header = {
      "Content-Type": "application/json",
      "Access-Control-Allow-Origin": "*",
      "Authorization": "Bearer $token",
    };
    print("header");
    print(header.toString());
    print("token");
    print(Services.pref.getString("token"));
    var res = await Future.any([
      http.get(Uri.parse(url), headers: header),
      Future.delayed(const Duration(seconds: 5))
    ]);
    if (res == null) {
      return "{}";
    }
    if (res.statusCode == 200) {
      return res.body;
    }
  }

  /// Get Levels By BMI
  static Future<List> getLevelsByBMI0(int age, String Gender, bmiRange) async {
    List list = [];
    var data = await httpPost(
      "${baseURL}report/getall",
      jsonEncode({"Age": age, "Gender": Gender, "bmiRange": bmiRange}),
    );
    print(
      "${baseURL}report/getall" +
          jsonEncode({"Age": age, "Gender": Gender, "bmiRange": bmiRange}),
    );
    data = jsonDecode(data);
    print(data);
    if (data["message"] == "Document found Sucessfully" &&
        data["data"] is List) {
      list = (data["data"] as List);
    }
    return list;
  }

  static Future<String> getfoodListByStatus(String status, String type) async {
    try {
      print("🔵 Calling API with status: $status");
      var data = await httpPost(
        "${baseURL}food/getfoodlst",
        jsonEncode({"status": status, "type": type}),
      );

      print("🟢 Raw Response: $data");

      if (data is List) {
        // If the API directly returns a list, wrap it in a JSON object
        data = jsonEncode(
            {"message": "Documents retrieved successfully", "data": data});
      }

      return data; // Ensure we always return a String
    } catch (e) {
      print("🔴 Error calling API: $e");
      return jsonEncode({
        "message": "Error",
        "data": []
      }); // Return a valid JSON format in case of error
    }
  }

  static Future<Map<String, dynamic>> insertLogin(
      String mblNo, String password) async {
    try {
      print("Login attempt with mobile: $mblNo");
      print("API Endpoint: ${baseURL}api/login");

      final response = await http
          .post(
            Uri.parse("${baseURL}api/login"),
            headers: {"Content-Type": "application/json"},
            body: jsonEncode({"mobileno": mblNo, "pwd": password}),
          )
          .timeout(const Duration(seconds: 30));

      print("Response status: ${response.statusCode}");
      print("Response body: ${response.body}");

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (data['success'] == true) {
          // Save user data to shared preferences
          await _saveUserData(data);

          // Update controller state
          controller.updateParent(
            newparentName: data["data"]["parentsname"].toString(),
            newparentMobile: data["data"]["mobileno"].toString(),
            newparentId: data["data"]["_id"].toString(),
          );

          return data['data'] as Map<String, dynamic>;
        } else {
          throw Exception(
              data['message'] ?? 'Login failed: Invalid credentials');
        }
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } on TimeoutException {
      throw Exception(
          'Request timed out. Please check your internet connection');
    } on http.ClientException catch (e) {
      throw Exception('Network error: ${e.message}');
    } on FormatException {
      throw Exception('Invalid server response format');
    } catch (e) {
      throw Exception('Login failed: ${e.toString()}');
    }
  }

  static Future<void> _saveUserData(Map<String, dynamic> data) async {
    try {
      final userData = data['data'];
      await pref.setString("userId", userData["_id"]);
      await pref.setString("parentsname", userData["parentsname"]);
      await pref.setString("mobileno", userData["mobileno"].toString());
      await pref.setString("pwd", userData["pwd"]);
      await pref.setBool("isActive", userData["isActive"]);
      await pref.setString("status", userData["status"]);
      await pref.setString("parentId", userData["_id"]);
      await pref.setString("createdAt", userData["createdAt"]);
    } catch (e) {
      print("Error saving user data: $e");
      throw Exception('Failed to save user session');
    }
  }

  static Future<List<dynamic>> getChallengeByCategory(
      Map<String, dynamic> input) async {
    try {
      final response = await http.post(
        Uri.parse('${baseURL}/challenge/getbycategory'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(input),
      );

      final Map<String, dynamic> result = jsonDecode(response.body);

      if (response.statusCode == 200 && result['success'] == true) {
        return result['data'];
      } else {
        throw Exception('Failed to load data: ${result['message']}');
      }
    } catch (e) {
      print("❌ Error in getChallengeByCategory: $e");
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getAchievements(
      String childId) async {
    try {
      var response = await http.post(
        Uri.parse("${baseURL}challenge/getAchievements"),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode({"childId": childId}),
      );

      print("🔵 API URL: ${baseURL}challenge/getAchievements");
      print("📤 Request Body: ${jsonEncode({"childId": childId})}");
      print("🟡 Status Code: ${response.statusCode}");
      print("🟢 API Response: ${response.body}");

      if (response.statusCode != 200) {
        print(
            "❌ API Error: ${response.statusCode}, Response: ${response.body}");
        return [];
      }

      final data = jsonDecode(response.body);

      if (data['success'] == true &&
          data.containsKey('data') &&
          data['data'] is List) {
        return List<Map<String, dynamic>>.from(data['data']);
      } else {
        print("⚠️ No achievements data found.");
        return [];
      }
    } catch (e) {
      print("❌ Exception in API Call: $e");
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getChallengesByDate({
    required String childId,
    required String startDate,
    required String endDate,
    String challengeType = "",
  }) async {
    try {
      var response = await http.post(
        Uri.parse("${baseURL}challenge/getByDate"),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "childId": childId,
          "startDate": startDate,
          "endDate": endDate,
          "challengeType": challengeType
        }),
      );

      print("🔵 API URL: ${baseURL}challenge/getByDate");
      print("📤 Request Body: ${jsonEncode({
            "childId": childId,
            "startDate": startDate,
            "endDate": endDate,
            "challengeType": challengeType
          })}");
      print("🟡 Status Code: ${response.statusCode}");
      print("🟢 API Response: ${response.body}");

      if (response.statusCode != 200) {
        print(
            "❌ API Error: ${response.statusCode}, Response: ${response.body}");
        return [];
      }

      final data = jsonDecode(response.body);

      if (data['success'] == true &&
          data.containsKey('data') &&
          data['data'] is List) {
        return List<Map<String, dynamic>>.from(data['data']);
      }

      print("⚠️ No challenges data found or data format incorrect");
      return [];
    } catch (e) {
      print("❌ Exception in API Call: $e");
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getChallengeHistory({
    required String childId,
    required String challengeType,
  }) async {
    try {
      var response = await http.post(
        Uri.parse("${baseURL}challenge/getchildbychallenge"),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "childid": childId,
          // "challengeType": challengeType
        }),
      );

      print("🔵 API URL: ${baseURL}challenge/getchildbychallenge");
      print("📤 Request Body: ${jsonEncode({
            "childid": childId,
            // "challengeType": challengeType
          })}");
      print("🟡 Status Code: ${response.statusCode}");
      print("🟢 API Response: ${response.body}");

      if (response.statusCode != 200) {
        print(
            "❌ API Error: ${response.statusCode}, Response: ${response.body}");
        return [];
      }

      final data = jsonDecode(response.body);

      if (data['status'] == true &&
          data.containsKey('data') &&
          data['data'] is List) {
        // Get the first child data (assuming only one child is returned)
        var childData = data['data'][0];

        // Check if challenges exist and is a List
        if (childData.containsKey('challenges') &&
            childData['challenges'] is List) {
          // Convert each challenge to Map<String, dynamic> and filter by type
          List<Map<String, dynamic>> filteredChallenges = [];

          for (var challenge in childData['challenges']) {
            if (challenge is Map &&
                challenge['challengeType'] == challengeType) {
              filteredChallenges.add({
                'count': challenge['count'] ?? 0,
                'date': challenge['datetime']?.toString() ?? 'No date',
                'type': challenge['challengeType']?.toString() ?? 'Unknown',
              });
            }
          }

          return filteredChallenges;
        }
      }

      print("⚠️ No challenges data found or data format incorrect");
      return [];
    } catch (e) {
      print("❌ Exception in API Call: $e");
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getChildRank({
    required String challengeType,
  }) async {
    try {
      var response = await http.post(
        Uri.parse("${baseURL}challenge/getchallenge"),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode(
            {"challengeType": challengeType, "age": controller.age.value}),
      );
      print("🔵 API URL: ${baseURL}challenge/getchallenge");
      print("📤 Request Body: ${jsonEncode({"challengeType": challengeType})}");
      print("🟡 Status Code: ${response.statusCode}");
      print("🟢 API Response: ${response.body}");
      if (response.statusCode != 200) {
        print(
            "❌ API Error: ${response.statusCode}, Response: ${response.body}");
        return [];
      }
      final data = jsonDecode(response.body);
      if (data['success'] == true &&
          data.containsKey('data') &&
          data['data'] is List) {
        // Map each challenge document to the required format
        return (data['data'] as List).map((challenge) {
          return {
            'childName': challenge['childName'] ?? 'Unknown',
            'count': challenge['count'] ?? 0,
            'rank': challenge['rank'] ?? 0,
            'image': challenge['image'] ?? '', // Add if available
            'age': challenge['age'] ?? 0,
            'bmi': challenge['bmi'] ?? '0.0',
          };
        }).toList();
      }
      print("⚠️ No challenges data found or data format incorrect");
      return [];
    } catch (e) {
      print("❌ Exception in API Call: $e");
      return [];
    }
  }

  static Future<Map<String, dynamic>> signUp(String mblNo) async {
    try {
      var response = await http.post(
        Uri.parse("${baseURL}api/signup"),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          // "parentsname": parentName,
          "mobileno": mblNo,
          "createdBy": "User"
        }),
      );

      print("${baseURL}api/signup");
      print("Request Body: ${jsonEncode({
            // "parentsname": parentName,
            "mobileno": mblNo,
            "createdBy": "User"
          })}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        print("API Response: $data");

        if (data["success"] == true && data.containsKey("data")) {
          await pref.setString("userId", data["data"]["_id"]);
          // await pref.setString("parentsname", data["data"]["parentsname"]);
          await pref.setString("mobileno", data["data"]["mobileno"].toString());
          await pref.setBool("isActive", data["data"]["isActive"]);
          await pref.setString("status", data["data"]["status"]);
          await pref.setString("parentId", data["data"]["_id"]);
          await pref.setString("createdAt", data["data"]["createdAt"]);
          print("User details stored in SharedPreferences");
        }
        return data; // ✅ Return response
      } else {
        print("Failed to fetch user details: ${response.body}");
      }
    } catch (e) {
      print("Error: $e");
    }

    return {}; // Return empty map on failure
  }

  static Future<Map<String, dynamic>> insertChild(Object input) async {
    try {
      var response = await http.post(
        Uri.parse("${baseURL}api/createchild"),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode(input),
      );

      print("${baseURL}api/createchild");
      print("Request Body: ${jsonEncode(input)}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        print("API Response: $data");
        if (data["message"] == "User created Sucessfully") {
          return data as Map<String, dynamic>;
        } else if (data["message"] == "The food already exist") {
          return data as Map<String, dynamic>;
        }
      } else {
        print("Failed to fetch user details: ${response.body}");
      }
    } catch (e) {
      print("Error: $e");
    }

    return {}; // Return empty map on failure
  }

  static Future<Map<String, dynamic>> updateChild(Object input) async {
    try {
      var response = await http.post(
        Uri.parse("${baseURL}api/updatebyidchild"),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode(input),
      );

      print("${baseURL}api/updatebyidchild");
      print("Request Body: ${jsonEncode(input)}");

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        print("API Response: $data");
        if (data["Message"] == "Document updated successfully" &&
            data.containsKey("data")) {
          return data['data'] as Map<String, dynamic>;
        }
      } else {
        print("Failed to fetch child details: ${response.body}");
      }
    } catch (e) {
      print("Error: $e");
    }

    return {}; // Return empty map on failure
  }

  static Future<List<Map<String, dynamic>>> getChildren(
      String PhoneNumber) async {
    try {
      var response = await http.post(
        Uri.parse("${baseURL}api/getchild"),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode({"PhoneNumber": PhoneNumber}),
      );

      print("${baseURL}api/getchild");
      print("Request Body: ${jsonEncode({"PhoneNumber": PhoneNumber})}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print("API Response: $data");
        await pref.setString("parentId", data["parentId"]);

        if (data["message"] == "Documents retrieved successfully" &&
            data.containsKey("data")) {
          return List<Map<String, dynamic>>.from(data["data"]);
        } else if (data["message"] == "Parent Not Found" &&
            data.containsKey("data")) {
          Get.offAll(NovaLoginScreen());
        }
      } else {
        print("Failed to fetch child details: ${response.body}");
      }
    } catch (e) {
      print("Error: $e");
    }

    return []; // Return an empty list on failure
  }

  static Future<List<Map<String, dynamic>>> getYourself(String userId) async {
    try {
      var response = await http.post(
        Uri.parse("${baseURL}api/getchild"),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode({"id": userId}),
      );

      print("${baseURL}api/getchild");
      print("Request Body: ${jsonEncode({"id": userId})}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print("API Response: $data");

        if (data["message"] == "Documents retrieved successfully" &&
            data.containsKey("selfData")) {
          return List<Map<String, dynamic>>.from(data["selfData"]);
        }
      } else {
        return [];
      }
    } catch (e) {
      print("Error: $e");
    }

    return []; // Return an empty list on failure
  }

  static Future<Map<String, dynamic>> createTodayreport(Object input) async {
    var response = await http.post(
      Uri.parse("${baseURL}report/create"),
      headers: {
        "Content-Type": "application/json",
      },
      body: jsonEncode(input),
    );
    print("${baseURL}report/create");
    print(jsonEncode(input));
    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      print("API Response: $data");
      if (data['message'] == "Inserted Successfully..." &&
          data['data'] is Map<String, dynamic>) {
        return data['data'] as Map<String, dynamic>;
      } else if (data['message'] == "Update Successfully..." &&
          data['data'] is Map<String, dynamic>) {
        return data['data'] as Map<String, dynamic>;
      } else {
        return {};
      }
    } else {
      throw Exception('Failed to fetch booking details.');
    }
  }

  static Future<List<Map<String, dynamic>>> getHistoryOfChildCount(
    Map<String, dynamic> input,
  ) async {
    try {
      var response = await http.post(
        Uri.parse("${baseURL}challenge/getchildbychallenge"),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode(input),
      );

      print("🔵 API URL: ${baseURL}challenge/getchildbychallenge");
      print("📤 Request Body: ${jsonEncode(input)}");
      print("🟡 Status Code: ${response.statusCode}");
      print("🟢 API Response: ${response.body}");

      if (response.statusCode != 200) {
        print(
            "❌ API Error: ${response.statusCode}, Response: ${response.body}");
        return [];
      }

      final data = jsonDecode(response.body);

      // Updated to match the actual API response structure
      if (data['status'] == true &&
          data.containsKey('data') &&
          data['data'] is List &&
          data['data'].isNotEmpty) {
        // The challenges are inside the first child object's 'challenges' array
        var childData = data['data'][0];
        if (childData.containsKey('challenges') &&
            childData['challenges'] is List) {
          return List<Map<String, dynamic>>.from(childData['challenges'])
              .where((challenge) =>
                  challenge["challengeType"] == input["challengeType"])
              .toList();
        }
      }

      print("⚠️ No challenge data found.");
      return [];
    } catch (e) {
      print("❌ Exception in API Call: $e");
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getDateWiseReport(
      String childid, String date) async {
    try {
      var response = await http.post(
        Uri.parse("${baseURL}report/getallreportbydate"),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode({"childid": childid, "date": date}),
      );

      // Debugging Information
      print("🔵 API URL: ${baseURL}report/getallreportbydate");
      print(
          "📤 Request Body: ${jsonEncode({"childid": childid, "date": date})}");
      print("🟡 Status Code: ${response.statusCode}");
      print("🟢 API Response: ${response.body}");

      if (response.statusCode != 200) {
        print(
            "❌ API Error: ${response.statusCode}, Response: ${response.body}");
        return [];
      }

      final data = jsonDecode(response.body);

      if (data['status'] == true &&
          data.containsKey('data') &&
          data['data'] is List) {
        return List<Map<String, dynamic>>.from(
            data['data']); // ✅ Return as a List
      } else {
        print("⚠️ No report found or invalid response format.");
        return [];
      }
    } catch (e) {
      print("❌ Exception in API Call: $e");
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getMaxAchievementCount(
      Object input) async {
    try {
      var response = await http.post(
        Uri.parse("${baseURL}challenge/getMaxAchievement"),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode(input),
      );

      print("🔵 API URL: ${baseURL}challenge/getMaxAchievement");
      print("📤 Request Body: ${jsonEncode(input)}");
      print("🟡 Status Code: ${response.statusCode}");
      print("🟢 API Response: ${response.body}");

      if (response.statusCode != 200) {
        print(
            "❌ API Error: ${response.statusCode}, Response: ${response.body}");
        return []; // Return an empty list in case of an error
      }

      final data = jsonDecode(response.body);

      if (data['success'] == true &&
          data.containsKey('data') &&
          data['data'] is List) {
        return List<Map<String, dynamic>>.from(
            data['data']); // Return the full list
      } else {
        print("⚠️ No data found.");
        return [];
      }
    } catch (e) {
      print("❌ Exception in API Call: $e");
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getWeekWiseReport(
    String childid,
    String startDate,
    String endDate,
  ) async {
    try {
      var response = await http.post(
        Uri.parse("${baseURL}report/getReportByDateRange"),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode(
            {"childid": childid, "startDate": startDate, "endDate": endDate}),
      );

      // Debugging Information
      print("🔵 API URL: ${baseURL}report/getReportByDateRange");
      print("📤 Request Body: ${jsonEncode({
            "childid": childid,
            "startDate": startDate,
            "endDate": endDate
          })}");
      print("🟡 Status Code: ${response.statusCode}");
      print("🟢 API Response: ${response.body}");

      if (response.statusCode != 200) {
        print(
            "❌ API Error: ${response.statusCode}, Response: ${response.body}");
        return [];
      }

      final data = jsonDecode(response.body);

      if (data['status'] == true &&
          data.containsKey('data') &&
          data['data'] is List) {
        return List<Map<String, dynamic>>.from(
            data['data']); // ✅ Return as a List
      } else {
        print("⚠️ No report found or invalid response format.");
        return [];
      }
    } catch (e) {
      print("❌ Exception in API Call: $e");
      return [];
    }
  }

  static Future<Map<String, dynamic>> getProfile() async {
    var response = await http.post(
      Uri.parse("${baseURL}api/getbyidchild"),
      headers: {
        "Content-Type": "application/json",
      },
      body: jsonEncode({
        "id": controller.childId.value,
      }),
    );
    print("getbyidchild");
    print("${baseURL}api/getbyidchild");
    print({
      "id": controller.childId.value,
    }.toString());
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      print(data);
      print(data['success']);
      if (data['message'] == "Document found successfully") {
        return data["data"] as Map<String, dynamic>;
      } else {
        return {};
      }
    } else {
      throw Exception('Failed to get profile details');
    }
  }

  static Future<Map<String, dynamic>> getViewersProfile(String? userId) async {
    try {
      final response = await http.post(
        Uri.parse("$baseURL/api/viewerChild"),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode(
            {"childId": controller.childId.value, "viewerId": userId}),
      );

      print("Request to: $baseURL/api/viewerChild");
      print("Payload: {id: $userId}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print("Response: $data");

        return data; // return full response including success, isFollower, isFollowing, data, etc.
      } else {
        return {
          "success": false,
          "message": "Failed to fetch profile. Status: ${response.statusCode}"
        };
      }
    } catch (e) {
      return {
        "success": false,
        "message": e.toString(),
      };
    }
  }

  static Future<String> uploadImageChild(String filePath) async {
    if (!await File(filePath).exists()) {
      EasyLoading.showError("File not found");
      return "";
    }

    var url = "${baseURL}api/Comparsedimageupload";
    var req = http.MultipartRequest("POST", Uri.parse(url));

    final mimeTypeData = lookupMimeType(filePath)?.split('/');
    if (mimeTypeData != null && mimeTypeData.length == 2) {
      req.files.add(await http.MultipartFile.fromPath(
        'image',
        filePath,
        contentType: MediaType(mimeTypeData[0], mimeTypeData[1]),
      ));
    } else {
      EasyLoading.showError("Unable to determine MIME type");
      return "";
    }

    print("Request: $req");
    print("Request Files: ${req.files}");

    try {
      // Show loading while uploading
      EasyLoading.show(status: 'Uploading...');

      // Send request
      var res = await req.send();
      var responseString = await res.stream.bytesToString();

      print("Response Status Code: ${res.statusCode}");
      print("Response Body: $responseString");

      if (res.statusCode == 200) {
        var responseJson = jsonDecode(responseString);

        print("Parsed JSON Response: $responseJson");

        if (responseJson.containsKey("ImageUploaded") &&
            responseJson["ImageUploaded"] != null) {
          EasyLoading.showSuccess("Upload successful");
          return responseJson["ImageUploaded"].toString();
        } else {
          EasyLoading.showError("Key 'ImageUploaded' not found in response");
          return "";
        }
      } else {
        EasyLoading.showError("Upload failed");
        return "";
      }
    } catch (e) {
      print("Error: $e");
      EasyLoading.showError("An error occurred: $e");
      return "";
    } finally {
      // Ensure loading is dismissed if not already done
      EasyLoading.dismiss();
    }
  }

  static Future<List<Map<String, dynamic>>> getTop3BasedOnChallenge(
      Object input) async {
    try {
      var response = await http.post(
        Uri.parse("${baseURL}challenge/gettopthree"),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode(input),
      );

      // Debugging Information
      print("🔵 API URL: ${baseURL}challenge/gettopthree");
      print("📤 Request Body: body: ${jsonEncode(input)}");
      print("🟡 Status Code: ${response.statusCode}");
      print("🟢 API Response: ${response.body}");

      if (response.statusCode != 200) {
        print(
            "❌ API Error: ${response.statusCode}, Response: ${response.body}");
        return [];
      }
      final data = jsonDecode(response.body);
      if (data['success'] == true &&
          data.containsKey('data') &&
          data['data'] is List) {
        return List<Map<String, dynamic>>.from(
            data['data']); // ✅ Return as a List
      } else {
        print("⚠️ No report found for top 3");
        return [];
      }
    } catch (e) {
      print("❌ Exception in API Call: $e");
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getTopAchievementRunning(
      String childid) async {
    final token = Services.pref.getString("token");
    final url = Uri.parse("${baseURL}/running/getBestAchievment/$childid");
    final response = await http.get(url, headers: {
      "Content-Type": "application/json",
      "Access-Control-Allow-Origin": "*",
      "Authorization": "Bearer $token"
    });

    if (response.statusCode == 200) {
      var body = json.decode(response.body);
      print("🎯 Decoded response: $body");

      if (body is Map && body['success'] == true && body['data'] is List) {
        return List<Map<String, dynamic>>.from(body['data']);
      } else {
        throw Exception("Invalid response structure");
      }
    } else {
      throw Exception(
          "Failed to load achievement data. Status code: ${response.statusCode}");
    }
  }

  static Future<List<Map<String, dynamic>>> getTopAchievementCycling(
      String childId) async {
    final url = Uri.parse("${baseURL}/running/getRunningBestAchievment");

    final body = json.encode({"childId": childId, "challenge": "Cycling"});

    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
      },
      body: body,
    );

    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);
      print("🎯 Decoded Cycling Achievement: $decoded");

      if (decoded is Map &&
          decoded['success'] == true &&
          decoded['data'] is List) {
        return List<Map<String, dynamic>>.from(decoded['data']);
      } else {
        throw Exception("Invalid response structure");
      }
    } else {
      throw Exception(
          "Failed to load cycling achievement. Status code: ${response.statusCode}");
    }
  }

  static Future<List<Map<String, dynamic>>> getRunningHistoryByChild(
      String childId) async {
    final token = pref.getString("token");
    final url = Uri.parse("${baseURL}/running/getByChildId/$childId");

    print("📡 Fetching running history from: $url");
    print("🪙 Token: $token");

    final response = await http.get(url, headers: {
      "Content-Type": "application/json",
      "Access-Control-Allow-Origin": "*",
      "Authorization": "Bearer $token"
    });

    if (response.statusCode == 200) {
      var body = json.decode(response.body);
      print("🎯 History response: $body");

      if (body is Map && body['success'] == true && body['data'] is List) {
        return List<Map<String, dynamic>>.from(body['data']);
      } else {
        throw Exception("Invalid response structure");
      }
    } else {
      throw Exception(
          "Failed to load running history. Status code: ${response.statusCode}");
    }
  }

  static Future<List<Map<String, dynamic>>> getRunningHistoryByChild1(
    Map<String, dynamic> input,
  ) async {
    try {
      final token = pref.getString("token");
      final url = Uri.parse(
          "${baseURL}running/getRunningByChildId"); // Updated endpoint

      print("📡 API URL: $url");
      print("🪙 Token: $token");
      print("📤 Request Body: ${jsonEncode(input)}");

      final response = await http.post(
        url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token"
        },
        body: jsonEncode(input),
      );

      print("🟡 Status Code: ${response.statusCode}");
      print("🟢 API Response: ${response.body}");

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print("🎯 History response: $data");

        if (data['success'] == true) {
          return List<Map<String, dynamic>>.from(data['data']);
        }
      }

      throw Exception('Failed to load running history');
    } catch (e) {
      print("RunningService - Error fetching history: $e");
      rethrow;
    }
  }

  static Future<List<Map<String, dynamic>>> getCyclingHistoryByChild(
    Map<String, dynamic> input,
  ) async {
    try {
      final token = pref.getString("token");
      final url = Uri.parse("${baseURL}running/getCyclingHistory");

      print("📡 API URL: $url");
      print("🪙 Token: $token");
      print("📤 Request Body: ${jsonEncode(input)}");

      final response = await http.post(
        url,
        headers: {
          "Content-Type": "application/json",
          // "Authorization": "Bearer $token"
        },
        body: jsonEncode(input),
      );

      print("🟡 Status Code: ${response.statusCode}");
      print("🟢 API Response: ${response.body}");

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print("🎯 History response: $data");

        if (data['success'] == true) {
          return List<Map<String, dynamic>>.from(data['data']);
        }
      }

      throw Exception('Failed to load cycling history');
    } catch (e) {
      print("CyclingService - Error fetching history: $e");
      rethrow;
    }
  }

  ///event category
  static Future<List<Map<String, dynamic>>> getAllCategories() async {
    try {
      final response = await http.get(
        Uri.parse("${baseURL}category/getAll"),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          return List<Map<String, dynamic>>.from(data['data']);
        }
      }
      throw Exception('Failed to load categories');
    } catch (e) {
      print("CategoryService - Error fetching categories: $e");
      rethrow;
    }
  }

  ///event subcategories
  static Future<List<Map<String, dynamic>>> getSubcategory(
      String categoryId) async {
    try {
      final response = await http.get(
        Uri.parse("${baseURL}subcategory/getbyCategory/$categoryId"),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          // Assuming the API returns a list of subcategories
          return List<Map<String, dynamic>>.from(data['data']);
        }
      }
      throw Exception('No more Events created in this yet.');
    } catch (e) {
      rethrow;
    }
  }

  ///runing start
  static Future<Map<String, dynamic>> createRunningChallenge({
    required String childId,
    required String? parentId,
  }) async {
    try {
      final now = DateTime.now();
      final startTime = "${now.hour}:${now.minute.toString().padLeft(2, '0')}";

      print(
          "API Request - childId: $childId, parentId: $parentId, startTime: $startTime");

      final response = await http
          .post(
            Uri.parse("${baseURL}running/create"),
            headers: {
              "Content-Type": "application/json",
              // Add authorization if needed:
              // "Authorization": "Bearer ${Services.pref.getString('token')}",
            },
            body: jsonEncode({
              "childId": childId,
              "parentId": parentId,
              "startTime": startTime,
            }),
          )
          .timeout(const Duration(seconds: 30));

      print(
          "API Response - Status: ${response.statusCode}, Body: ${response.body}");

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (data['success'] == true) {
          // Ensure the response contains required fields (e.g., '_id')
          if (data['_id'] == null) {
            throw Exception("Missing running challenge ID in response");
          }
          return data; // Return the full response
        } else {
          throw Exception(data['message'] ?? "Failed to create challenge");
        }
      } else {
        throw Exception(
          data['message'] ??
              "HTTP ${response.statusCode}: ${response.reasonPhrase}",
        );
      }
    } on TimeoutException {
      throw Exception("Request timed out. Please check your connection.");
    } on SocketException {
      throw Exception("No internet connection or server is unreachable.");
    } on FormatException {
      throw Exception("Invalid server response format.");
    } catch (e) {
      throw Exception("Failed to start running: ${e.toString()}");
    }
  }

  ///running end
  static Future<Map<String, dynamic>> endRunningChallenge({
    required String runningId,
    required String distance,
    required String steps,
    required String endTime,
    String socialMediaLink = "",
    required String isPosted,
  }) async {
    try {
      if (runningId.isEmpty) throw Exception("Running ID is required");
      if (double.tryParse(distance) == null)
        throw Exception("Invalid distance");
      if (int.tryParse(steps) == null) throw Exception("Invalid steps");
      print(
        "API Request - Ending run: $runningId, Distance: $distance, Steps: $steps, enftime: $endTime, social link: $socialMediaLink",
      );

      final response = await http
          .post(
            Uri.parse("${baseURL}running/end"),
            headers: {
              "Content-Type": "application/json",
              // Add authorization if needed:
              // "Authorization": "Bearer ${Services.pref.getString('token')}",
            },
            body: jsonEncode({
              "runnigId": runningId,
              "distance": distance,
              "steps": steps,
              "endTime": endTime,
              "socialMediaLink": socialMediaLink,
              "isPosted": isPosted
            }),
          )
          .timeout(const Duration(seconds: 30));
      print(
          "API Response - Status: ${response.statusCode}, Body: ${response.body}");
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200) {
        if (data['success'] == true) {
          return data;
        } else {
          throw Exception(data['message'] ?? "Failed to end challenge");
        }
      } else {
        throw Exception(
          data['message'] ??
              "HTTP ${response.statusCode}: ${response.reasonPhrase}",
        );
      }
    } on TimeoutException {
      throw Exception("Request timed out. Please try again.");
    } on SocketException {
      throw Exception("Network error. Check your connection.");
    } on FormatException {
      throw Exception("Invalid server response.");
    } catch (e) {
      throw Exception("Failed to end run: ${e.toString()}");
    }
  }

  ///create challenge
  static Future<Map<String, dynamic>> createChallenge(Object input) async {
    try {
      var response = await http.post(
        Uri.parse("${baseURL}challenge/create"),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode(input),
      );

      print("${baseURL}challenge/create");
      print(
        jsonEncode(input),
      );
      if (response.statusCode != 200) {
        print(
            "❌ API Error: ${response.statusCode}, Response: ${response.body}");
        return {};
      }

      final data = jsonDecode(response.body);
      print(data.toString());
      if (data['success'] == true && data.containsKey('data')) {
        return Map<String, dynamic>.from(data['data']);
      } else {
        print("⚠️ No report found or invalid response format.");
        return {};
      }
    } catch (e) {
      print("❌ Exception in API Call: $e");
      return {};
    }
  }

  ///createevent
  static Future<Map<String, dynamic>> createEvent({
    required String categoryId,
    required String categoryName,
    required String subcategoryId,
    required String subcategoryName,
    required String childId,
    required String parentId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse("$baseURL/event/create"),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "categoryId": categoryId,
          "categoryName": categoryName,
          "subcategoryId": subcategoryId,
          "subcategoryName": subcategoryName,
          "childId": childId,
          "parentId": parentId,
        }),
      );
      final responseData = jsonDecode(response.body);
      if (response.statusCode == 200 && responseData['success'] == true) {
        return responseData;
      }
      throw Exception(responseData['message'] ?? 'Failed to create event');
    } catch (e) {
      print('Error creating event: $e');
      rethrow;
    }
  }

  ///deleteRunningCHallege
  static Future<bool> deleteRunningChallenge(String runningId) async {
    try {
      final token = pref.getString("token");
      final url = Uri.parse("${baseURL}running/deleteRunning/$runningId");

      final headers = {
        "Content-Type": "application/json",
        // "Authorization": "Bearer $token",
      };
      final response = await http.get(
        url,
        headers: headers,
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['success'] == true;
      } else {
        throw Exception('Failed to delete challenge: ${response.statusCode}');
      }
    } on TimeoutException {
      throw Exception('Request timed out');
    } on SocketException {
      throw Exception('No internet connection');
    } catch (e) {
      throw Exception('Delete failed: ${e.toString()}');
    }
  }

  ///deleteEvent
  static Future<bool> deleteEventChallenge(
      String eventId, String childId) async {
    try {
      final response = await http.post(
        Uri.parse("${baseURL}event/deleteEvent"),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(
            {"id": eventId, "deletedBy": childId, "deletedByModel": "child"}),
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        return responseData['success'] == true;
      }
      return false;
    } catch (e) {
      print("Error deleting event: $e");
      return false;
    }
  }

  ///RunningUpdateapi
  static Future<Map<String, dynamic>> resetRunningChallenge({
    required String runningId,
    required DateTime date,
    required String startTime,
  }) async {
    try {
      final response = await http.post(
        Uri.parse("${baseURL}running/updateRunner"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer ${pref.getString("token")}",
        },
        body: jsonEncode({
          "id": runningId,
          "date": date.toIso8601String(),
          "startTime": startTime,
          "distance": "0",
          "steps": "0",
          "socialMediaLink": "https://picsum.photos/200/300"
        }),
      );

      print("🔄 Reset Running Challenge Request:");
      print("URL: ${baseURL}running/updateRunner");
      print("Body: ${jsonEncode({
            "id": runningId,
            "date": date.toIso8601String(),
            "startTime": startTime,
            "distance": "0",
            "steps": "0",
            "socialMediaLink": "https://picsum.photos/200/300"
          })}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          return data;
        } else {
          throw Exception(data['message'] ?? "Failed to reset challenge");
        }
      } else {
        throw Exception(
            'HTTP ${response.statusCode}: ${response.reasonPhrase}');
      }
    } on TimeoutException {
      throw Exception("Request timed out. Please try again.");
    } on SocketException {
      throw Exception("Network error. Check your connection.");
    } catch (e) {
      throw Exception("Failed to reset running challenge: ${e.toString()}");
    }
  }

  ///completed event
  static Future<Map<String, dynamic>> completeEvent({
    required String eventId,
    required String eventResult,
    String youtubelink = "https://picsum.photos/200",
  }) async {
    try {
      final response = await http.post(
        Uri.parse("$baseURL/event/completed"),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "eventId": eventId,
          "eventResult": eventResult,
          "youtubelink": youtubelink,
        }),
      );

      final responseData = jsonDecode(response.body);
      if (response.statusCode == 200 && responseData['success'] == true) {
        return responseData;
      }
      throw Exception(responseData['message'] ?? 'Failed to complete event');
    } catch (e) {
      print('Error completing event: $e');
      rethrow;
    }
  }

  //=============================================================================================
  ///waterIntakeApiStarts
//create WaterIntake
  static Future<Map<String, dynamic>> createWaterIntake({
    required String childId,
    required String parentId,
    required String intakeQuantity,
    required String createdBy,
  }) async {
    try {
      final Map<String, dynamic> bodyData = {
        "childId": childId,
        "parentId": parentId,
        "intakeQuantity": intakeQuantity,
        "createdBy": createdBy,
      };
      print("📦 Request Body: ${jsonEncode(bodyData)}");
      final response = await http.post(
        Uri.parse("$baseURL/water/create"),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(bodyData),
      );

      final responseData = jsonDecode(response.body);
      if (response.statusCode == 200 && responseData['success'] == true) {
        return responseData;
      }
      throw Exception(
          responseData['message'] ?? 'Failed to record water intake');
    } catch (e) {
      print('Error recording water intake: $e');
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> getWaterIntakeByDate({
    required String childId,
  }) async {
    try {
      final String currentDate =
          DateTime.now().toIso8601String().split('T').first;

      final Map<String, dynamic> bodyData = {
        "childId": childId,
        "startDate": currentDate,
        "endDate": currentDate,
      };

      print("📅 Get Water Intake Body: ${jsonEncode(bodyData)}");

      final response = await http.post(
        Uri.parse("$baseURL/water/getByDate"),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(bodyData),
      );

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200 && responseData['success'] == true) {
        final data = responseData['data'];

        if (data is List && data.isNotEmpty) {
          final intakeInfo = data[0];
          final totalIntake = intakeInfo['TotalInTake'] ?? 0;
          final needToAchieve = intakeInfo['NeedToAchieve'] ?? 0;
          final isCompleted = intakeInfo['isCompleted'];
          final waterIntakeList =
              List<Map<String, dynamic>>.from(intakeInfo['waterIntake'] ?? []);

          print("✅ Total Intake: $totalIntake ml");
          print("✅ Remaining to Achieve: $needToAchieve ml");

          return {
            'TotalInTake': totalIntake,
            'NeedToAchieve': needToAchieve,
            "isCompleted": isCompleted,
            'waterIntake': waterIntakeList,
          };
        } else {
          print("ℹ️ No water intake records found for today.");
          return {
            'TotalInTake': 0,
            'NeedToAchieve': 0,
            'waterIntake': [],
          };
        }
      }

      throw Exception(
          responseData['message'] ?? 'Failed to fetch water intake by date');
    } catch (e) {
      print('❌ Error fetching water intake by date: $e');
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> getWaterIntakeByDateHome() async {
    try {
      final String currentDate =
          DateTime.now().toIso8601String().split('T').first;

      final Map<String, dynamic> bodyData = {
        "childId": controller.childId.value,
        "startDate": currentDate,
        "endDate": currentDate,
      };

      print("📅 Get Water Intake Body: ${jsonEncode(bodyData)}");

      final response = await http.post(
        Uri.parse("$baseURL/water/getByDate"),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(bodyData),
      );

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200 && responseData['success'] == true) {
        final data = responseData['data'];

        if (data is List && data.isNotEmpty) {
          final intakeInfo = data[0];
          final totalIntake = intakeInfo['TotalInTake'] ?? 0;
          final needToAchieve = intakeInfo['NeedToAchieve'] ?? 0;
          final isCompleted = intakeInfo['isCompleted'];
          final waterIntakeList =
              List<Map<String, dynamic>>.from(intakeInfo['waterIntake'] ?? []);

          print("✅ Total Intake: $totalIntake ml");
          print("✅ Remaining to Achieve: $needToAchieve ml");

          return {
            'TotalInTake': totalIntake,
            'NeedToAchieve': needToAchieve,
            "isCompleted": isCompleted,
            'waterIntake': waterIntakeList,
          };
        } else {
          print("ℹ️ No water intake records found for today.");
          return {
            'TotalInTake': 0,
            'NeedToAchieve': 0,
            'waterIntake': [],
          };
        }
      }

      throw Exception(
          responseData['message'] ?? 'Failed to fetch water intake by date');
    } catch (e) {
      print('❌ Error fetching water intake by date: $e');
      rethrow;
    }
  }

  static Future<List<Map<String, dynamic>>> getDateWisePlan(
      String childid, String date) async {
    try {
      var response = await http.post(
        Uri.parse("${baseURL}prePlan/getByCurrentDate"),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode({"childid": childid, "date": date}),
      );

      // Debugging Information
      print("🔵 API URL: ${baseURL}prePlan/getByCurrentDate");
      print(
          "📤 Request Body: ${jsonEncode({"childid": childid, "date": date})}");
      print("🟡 Status Code: ${response.statusCode}");
      print("🟢 API Response: ${response.body}");

      if (response.statusCode != 200) {
        print(
            "❌ API Error: ${response.statusCode}, Response: ${response.body}");
        return [];
      }

      final data = jsonDecode(response.body);

      if (data['success'] == true &&
          data.containsKey('data') &&
          data['data'] is List) {
        return List<Map<String, dynamic>>.from(
            data['data']); // ✅ Return as a List
      } else {
        print("⚠️ No report found or invalid response format.");
        return [];
      }
    } catch (e) {
      print("❌ Exception in API Call: $e");
      return [];
    }
  }

  static Future<Map<String, dynamic>> createPlan(Object input) async {
    var response = await http.post(
      Uri.parse("${baseURL}prePlan/createPrePlan"),
      headers: {
        "Content-Type": "application/json",
      },
      body: jsonEncode(input),
    );
    print("${baseURL}prePlan/createPrePlan");
    print(jsonEncode(input));
    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      print("API Response: $data");
      if (data['message'] == "Inserted Successfully..." &&
          data['data'] is Map<String, dynamic>) {
        return data['data'] as Map<String, dynamic>;
      } else if (data['message'] == "Update Successfully..." &&
          data['data'] is Map<String, dynamic>) {
        return data['data'] as Map<String, dynamic>;
      } else {
        return {};
      }
    } else {
      throw Exception('Failed to fetch booking details.');
    }
  }

  static Future<List<Map<String, dynamic>>> getAdminEvents() async {
    try {
      final response = await http.get(
        Uri.parse("${baseURL}adminEvent/getAll"),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          // Assuming the API returns a list of subcategories
          return List<Map<String, dynamic>>.from(data['data']);
        }
      }
      throw Exception('No more Events created in this yet.');
    } catch (e) {
      rethrow;
    }
  }

  static Future<List<dynamic>> getFollowersOrFollowings(
      Map<String, dynamic> input) async {
    try {
      final response = await http.post(
        Uri.parse('${baseURL}/api/getFollowers'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(input),
      );

      final Map<String, dynamic> result = jsonDecode(response.body);

      if (response.statusCode == 200 && result['success'] == true) {
        return result['data'];
      } else {
        throw Exception(
            'Failed to load data: ${result['message'] ?? 'Unknown error'}');
      }
    } catch (e) {
      print("❌ Error in getFollowersOrFollowings: $e");
      return [];
    }
  }

  // static Future<Map<String, dynamic>> updateFollowingStatus(
  //     Object input) async {
  //   try {
  //     var response = await http.post(
  //       Uri.parse("${baseURL}api/Updatefollowing"),
  //       headers: {
  //         "Content-Type": "application/json",
  //       },
  //       body: jsonEncode(input),
  //     );
  //     print("${baseURL}api/Updatefollowing");
  //     print("Request Body: ${jsonEncode(input)}");
  //     if (response.statusCode == 200 || response.statusCode == 201) {
  //       final data = jsonDecode(response.body);
  //       print("API Response: $data");
  //       if (data.containsKey("data")) {
  //         return data["data"] as Map<String, dynamic>;
  //       }
  //     } else {
  //       print("Failed to update follow status: ${response.body}");
  //     }
  //   } catch (e) {
  //     print("Error: $e");
  //   }
  //   return {}; // Return empty map on failure
  // }
  static Future<Map<String, dynamic>> updateFollowingStatus(
      Object input) async {
    try {
      var response = await http.post(
        Uri.parse("${baseURL}api/Updatefollowing"),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode(input),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        print("API Response: $data");
        return data; // Return the full response (contains "success" and "data")
      } else {
        print("Failed to update follow status: ${response.body}");
      }
    } catch (e) {
      print("Error: $e");
    }
    return {}; // Return empty map on failure
  }

  static Future<Map<String, dynamic>> updateFollowStatus(Object input) async {
    try {
      var response = await http.post(
        Uri.parse("${baseURL}api/Updatefollower"),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode(input),
      );
      print("${baseURL}api/Updatefollower");
      print("Request Body: ${jsonEncode(input)}");
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        print("API Response: $data");
        if (data.containsKey("data")) {
          return data["data"] as Map<String, dynamic>;
        }
      } else {
        print("Failed to update follow status: ${response.body}");
      }
    } catch (e) {
      print("Error: $e");
    }
    return {}; // Return empty map on failure
  }

  static Future<String> sendOTP(String mobileNo) async {
    String otp = "";
    var data = await httpPost("${baseURL}api/sendOtp",
        jsonEncode({"number": mobileNo, "appName": "Mission-2040"}));
    print("${baseURL}api/sendOtp" +
        jsonEncode({"number": mobileNo, "appName": "Mission-2040"}));
    data = jsonDecode(data);
    print(data);
    print(data[otp].toString());
    if (data["otp"] != "") {
      otp = data["otp"];
    }
    return otp;
  }

  static Future<bool> mobileNoAlreadyExists(String mobileNo) async {
    try {
      final response = await http.get(
        Uri.parse("${baseURL}api/alreadyExistNumber/$mobileNo"),
      );
      final data = jsonDecode(response.body);
      print("API Response: $data");
      return data["isAvailable"] == true;
    } catch (e) {
      return false;
    }
  }

  static Future<Map<String, dynamic>> getDetailsWithMobileNumber(
      String mblNo) async {
    try {
      var response = await http.post(
        Uri.parse("${baseURL}api/getWithPhoneNumber"),
        headers: {
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "mobileno": mblNo,
        }),
      );

      print("${baseURL}api/getWithPhoneNumber");
      print("Request Body: ${jsonEncode({
            "mobileno": mblNo,
          })}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print("API Response: $data");

        if (data["success"] == true && data.containsKey("data")) {
          await pref.setString("userId", data["data"]["_id"]);
          await pref.setString("parentsname", data["data"]["parentsname"]);
          await pref.setString("mobileno", data["data"]["mobileno"].toString());
          await pref.setBool("isActive", data["data"]["isActive"]);
          await pref.setString("status", data["data"]["status"]);
          await pref.setString("parentId", data["data"]["_id"]);
          await pref.setString("createdAt", data["data"]["createdAt"]);
          print("User details stored in SharedPreferences");
        }
        return data; // ✅ Return response
      } else {
        print("Failed to fetch user details: ${response.body}");
      }
    } catch (e) {
      print("Error: $e");
    }

    return {}; // Return empty map on failure
  }

  // static Future<List<Map<String, dynamic>>> getPostsByStatus(
  //     String status) async {
  //   final url = Uri.parse("${baseURL}challenge/getAllChallenges");
  //   print("📡 Fetching posts from: $url");
  //
  //   final response = await http.post(
  //     url,
  //     headers: {'Content-Type': 'application/json'},
  //     body: jsonEncode({
  //       "childId": controller.childId.value,
  //       // "childId":"67d9205bac341573e3f8eda1",
  //       "challengeType": "",
  //       "status": status,
  //     }),
  //   );
  //
  //   print("🎯 Posts response: ${response.body}");
  //   print(
  //     "🎯 Posts encode: " +
  //         jsonEncode({
  //           "childId": controller.childId.value,
  //           "challengeType": "",
  //           "status": status,
  //         }),
  //   );
  //   if (response.statusCode == 200) {
  //     var body = json.decode(response.body);
  //
  //     if (body is Map && body['success'] == true && body['data'] is List) {
  //       return List<Map<String, dynamic>>.from(body['data']);
  //     } else {
  //       throw Exception("Invalid response structure");
  //     }
  //   } else {
  //     throw Exception(
  //         "Failed to load posts. Status code: ${response.statusCode}");
  //   }
  // }
  static Future<Map<String, dynamic>> getPostsByStatus(
    String status, {
    int skip = 1,
    int limit = 10,
  }) async {
    final url = Uri.parse("${baseURL}/challenge/getAllChallenges");
    print("📡 Fetching posts from: $url");

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "childId": Get.find<FoodController>().childId.value,
          "challengeType": "",
          "status": status,
          "skip": skip,
          "limit": limit,
        }),
      );
      print('API Response: ${response.body}');
      if (response.statusCode == 200) {
        if (response.body.isEmpty) {
          return {
            'success': false,
            'message': 'Empty response from server',
            'data': [],
          };
        }
        final body = json.decode(response.body);
        print('First item childInfo: ${body['data'][0]['childInfo']}');
        if (body is Map<String, dynamic> &&
            body['success'] is bool &&
            body['data'] is List) {
          return body;
        } else {
          return {
            'success': false,
            'message': 'Invalid response structure',
            'data': [],
          };
        }
      } else {
        return {
          'success': false,
          'message':
              'Failed to load posts. Status code: ${response.statusCode}',
          'data': [],
        };
      }
    } catch (e) {
      print("Error in getPostsByStatus: $e");
      return {
        'success': false,
        'message': 'Error fetching posts: $e',
        'data': [],
      };
    }
  }

  static Future<List<Map<String, dynamic>>>
      getRunningHistoryByProfileChild() async {
    final token = pref.getString("token");
    final String childId = controller.childId.value;

    final url = Uri.parse("${baseURL}/running/getByChildId/$childId");

    print("📡 Fetching running history from: $url");
    print("🪙 Token: $token");

    final response = await http.get(url, headers: {
      "Content-Type": "application/json",
      "Access-Control-Allow-Origin": "*",
      "Authorization": "Bearer $token"
    });

    if (response.statusCode == 200) {
      var body = json.decode(response.body);
      print("🎯 History response: $body");

      if (body is Map && body['success'] == true && body['data'] is List) {
        return List<Map<String, dynamic>>.from(body['data']);
      } else {
        throw Exception("Invalid response structure");
      }
    } else {
      throw Exception(
          "Failed to load running history. Status code: ${response.statusCode}");
    }
  }

  static Future<List<Map<String, dynamic>>>
      getCyclingHistoryByProfileChild() async {
    final String childId = controller.childId.value;
    final url = Uri.parse("${baseURL}/running/getCyclingHistory");
    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
      },
      body: json.encode({"childId": childId, "challenge": "Cycling"}),
    );

    print("📥 Status Code: ${response.statusCode}");
    print("📥 Response Body: ${response.body}");

    if (response.statusCode == 200) {
      var body = json.decode(response.body);
      print("🎯 Cycling history response: $body");

      if (body is Map && body['success'] == true && body['data'] is List) {
        return List<Map<String, dynamic>>.from(body['data']);
      } else {
        throw Exception("Invalid response structure");
      }
    } else {
      throw Exception(
          "Failed to load cycling history. Status code: ${response.statusCode}");
    }
  }

  static Future<List<Map<String, dynamic>>> getChildByChallenge({
    required String challengeType,
  }) async {
    final url = Uri.parse('$baseURL/challenge/getchildbychallenge');

    final requestBody = {
      'childid': controller.childId.value,
      'challengeType': challengeType,
    };

    print('📤 API URL: $url');
    print('📦 Request Body: ${jsonEncode(requestBody)}');

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(requestBody),
    );

    print('📥 Status Code: ${response.statusCode}');
    print('📥 Response Body: ${response.body}');

    if (response.statusCode == 200) {
      final jsonResponse = jsonDecode(response.body);
      if (jsonResponse['status'] == true) {
        return List<Map<String, dynamic>>.from(jsonResponse['data']);
      }
    }
    return [];
  }

  static Future<void> convertDraftToPost(
      String status, String id, bool isRunning) async {
    final url = Uri.parse("${baseURL}challenge/changePostStatus");
    print("📡 Fetching posts from: $url");

    final bodyData = {
      "childid": controller.childId.value,
      "id": id,
      "status": status,
      "isRunning": isRunning
    };

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(bodyData),
    );

    print("🎯 Posts response: ${response.body}");
    print("🎯 Posts encode: ${jsonEncode(bodyData)}");

    if (response.statusCode == 200) {
      var body = json.decode(response.body);

      if (body is Map && body['success'] == true) {
        return; // success, no need to return a list
      } else {
        throw Exception("API call succeeded but did not return success = true");
      }
    } else {
      throw Exception(
          "Failed to load posts. Status code: ${response.statusCode}");
    }
  }

  ///Delete Post

  static Future<bool> deletePosts(
      String postId, String childId, bool isRunning) async {
    try {
      final response = await http.post(
        Uri.parse("${baseURL}challenge/DeletePost"),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(
            {"childid": childId, "id": postId, "isRunning": isRunning}),
      );
      print("${baseURL}challenge/DeletePost");
      print(
        jsonEncode({"childid": childId, "id": postId, "isRunning": isRunning}),
      );
      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        print("responseData");
        print(responseData.toString());
        return responseData['success'] == true;
      }
      return false;
    } catch (e) {
      print("Error deleting event: $e");
      return false;
    }
  }

  // static Future<bool> updateDeviceId(String childId) async {
  //   String? deviceId = "";
  //   try {
  //     FirebaseMessaging messaging = FirebaseMessaging.instance;
  //     await messaging.requestPermission();
  //     deviceId = await messaging.getToken();
  //
  //     print('Token: $deviceId');
  //   } catch (e) {
  //     print('Error getting device token: $e');
  //     deviceId = "";
  //   }
  //
  //   try {
  //     final response = await http.post(
  //       Uri.parse("${baseURL2}api/updatedeviceId"),
  //       headers: {'Content-Type': 'application/json'},
  //       body: jsonEncode(
  //           {"childid": childId, "newDeviceId": deviceId.toString()}),
  //     );
  //     print("${baseURL2}api/updatedeviceId");
  //     print(
  //       jsonEncode({"childid": childId, "newDeviceId": deviceId.toString()}),
  //     );
  //     print("response: " + response.toString());
  //     print(response.statusCode.toString());
  //     if (response.statusCode == 200) {
  //       final responseData = jsonDecode(response.body);
  //       print("responseData");
  //       print(responseData.toString());
  //       print(responseData['success'].toString());
  //       return responseData['success'] == true;
  //     }
  //     return false;
  //   } catch (e) {
  //     print("Error updateDeviceId event: $e");
  //     return false;
  //   }
  // }

  static Future<bool> RemoveDeviceID(String childId) async {
    var deviceId = pref.getString("device_token").toString() ?? "";
    try {
      final response = await http.post(
        Uri.parse("${baseURL}api/deviceIdByChildId"),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({"childId": childId, "deviceId": deviceId.toString()}),
      );
      print("${baseURL}api/deviceIdByChildId");
      print(
        jsonEncode({"childId": childId, "deviceId": deviceId.toString()}),
      );
      print("response: " + response.toString());
      print(response.statusCode.toString());
      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        print("responseData");
        print(responseData.toString());
        print(responseData['success'].toString());
        return responseData['success'] == true;
      }
      return false;
    } catch (e) {
      print("Error updateDeviceId event: $e");
      return false;
    }
  }

  static Future<bool> AddDeviceID(String childId) async {
    var deviceId = pref.getString("device_token").toString() ?? "";
    try {
      final response = await http.post(
        Uri.parse("${baseURL}api/deviceIdByChildId"),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({"childId": childId, "deviceId": deviceId.toString()}),
      );
      print(
          "zcsfcddddfff===============================================================${baseURL}}api/deviceIdByChildId");
      print(
        jsonEncode({"childId": childId, "deviceId": deviceId.toString()}),
      );
      print("response: " + response.toString());
      print(response.statusCode.toString());
      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        print("responseData");
        print(responseData.toString());
        print(responseData['success'].toString());
        return responseData['success'] == true;
      }
      return false;
    } catch (e) {
      print("Error updateDeviceId event: $e");
      return false;
    }
  }

  // static Future<bool> clearDeviceId(String childId) async {
  //   try {
  //     final response = await http.post(
  //       Uri.parse("${baseURL2}api/cleardeviceId"),
  //       headers: {'Content-Type': 'application/json'},
  //       body: jsonEncode({"childid": childId}),
  //     );
  //     print("${baseURL2}api/cleardeviceId");
  //     print(
  //       jsonEncode({"childid": childId}),
  //     );
  //     if (response.statusCode == 200) {
  //       final responseData = jsonDecode(response.body);
  //       print("responseData");
  //       print(responseData.toString());
  //       return responseData['success'] == true;
  //     }
  //     return false;
  //   } catch (e) {
  //     print("Error clearDeviceId event: $e");
  //     return false;
  //   }
  // }

  ///Chat Feature

  static Future<List<Map<String, dynamic>>> loadConversations(
      int page, limit, String search) async {
    final url = Uri.parse('${SocketService.apiUrl}chat/chat_connections');

    final requestBody = {
      "senderId": controller.childId.value,
      "page": page,
      "limit": limit,
      "search": search
    };

    print('📤 API URL: $url');
    print('📦 Request Body: ${jsonEncode(requestBody)}');

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(requestBody),
    );

    print('📥 Status Code: ${response.statusCode}');
    print('📥 Response Body: ${response.body}');

    if (response.statusCode == 200) {
      final jsonResponse = jsonDecode(response.body);
      if (jsonResponse['success'] == true) {
        return List<Map<String, dynamic>>.from(jsonResponse['data']);
      }
    }
    return [];
  }

  static Future<List<Map<String, dynamic>>> loadMsg(
    String recipientId,
    int page,
    limit,
  ) async {
    final url = Uri.parse('${SocketService.apiUrl}chat/messages');

    final requestBody = {
      "senderId": controller.childId.value,
      "recipientId": recipientId,
      "page": page,
      "limit": limit
    };

    print('📤 API URL: $url');
    print('📦 Request Body: ${jsonEncode(requestBody)}');

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(requestBody),
    );

    print('📥 Status Code: ${response.statusCode}');
    print('📥 Response Body: ${response.body}');

    if (response.statusCode == 200) {
      final jsonResponse = jsonDecode(response.body);
      if (jsonResponse['success'] == true) {
        return List<Map<String, dynamic>>.from(jsonResponse['data']);
      }
    }
    return [];
  }

  static Future<List<Map<String, dynamic>>> followersFollowingForChat(
      String id, int page, limit, String search) async {
    final url = Uri.parse('${SocketService.apiUrl}chat/followers_followings');

    final requestBody = {
      "_id": id,
      "page": page,
      "limit": limit,
      "search": search
    };

    print('📤 API URL: $url');
    print('📦 Request Body: ${jsonEncode(requestBody)}');

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(requestBody),
    );

    print('📥 Status Code: ${response.statusCode}');
    print('📥 Response Body: ${response.body}');

    if (response.statusCode == 200) {
      final jsonResponse = jsonDecode(response.body);
      if (jsonResponse['success'] == true) {
        return List<Map<String, dynamic>>.from(jsonResponse['data']);
      }
    }
    return [];
  }

//*****************************************************************************//
  static Future<Map<String, dynamic>> fetchEventsByCategory({
    required String category,
    required int year,
    required String season,
    required String gender,
  }) async {
    final response = await http.post(
      Uri.parse('$baseURL/olympics/getByCategory'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'category': category,
        'Year': year,
        'Season': season,
        'gender': gender,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['success'] == true) {
        return {
          'data': List<String>.from(data['data']),
        };
      } else {
        throw Exception('API returned success: false');
      }
    } else {
      throw Exception('Failed to load events: ${response.statusCode}');
    }
  }

  static Future<Map<String, dynamic>> fetchMedalistsByEvent({
    required String event,
    required int year,
    required String season,
  }) async {
    final response = await http.post(
      Uri.parse('$baseURL/olympics/getByGame'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'Event': event,
        'Year': year,
        'Season': season,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['success'] == true) {
        return {
          'data': List<Map<String, dynamic>>.from(data['data']),
        };
      } else {
        throw Exception('API returned success: false');
      }
    } else {
      throw Exception('Failed to load medalists: ${response.statusCode}');
    }
  }

  static Future<List<dynamic>> fetchOlympicData() async {
    try {
      final response =
          await http.get(Uri.parse('$baseURL/olympicsYear/getAll'));
      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        if (jsonData['success'] == true) {
          return jsonData['data'];
        } else {
          throw Exception('API returned success: false');
        }
      } else {
        throw Exception('Failed to load Olympic data');
      }
    } catch (e) {
      print('Error fetching Olympic data: $e');
      throw e; // Re-throw the exception to handle it in the UI
    }
  }

  static Future<Map<String, dynamic>> fetchSportsCategories({
    required int year,
    required String season,
  }) async {
    final response = await http.post(
      Uri.parse('$baseURL/olympics/getCategory'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'Year': year,
        'Season': season,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['success'] == true) {
        return {
          'YearData': data['YearData'],
          'data': List<String>.from(data['data']),
        };
      } else {
        throw Exception('API returned success: false');
      }
    } else {
      throw Exception(
          'Failed to load sports categories: ${response.statusCode}');
    }
  }

  static Future<Map<String, dynamic>> fetchWeeklyChallenges({
    required String childId,
    String challengeType = "",
    String status = "",
  }) async {
    final response = await http.post(
      Uri.parse('$baseURL/challenge/getWeeklyChallenges'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'childId': childId,
        'challengeType': challengeType,
        'status': "",
      }),
    );
    print('Status Code: ${response.statusCode}');
    print('Response Body: ${response.body}');

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      print('Parsed Response Data: $data');
      if (data['success'] == true) {
        return data;
      } else {
        print('API success field is false');
        throw Exception('API returned success: false');
      }
    } else {
      print('Failed with status: ${response.statusCode}');
      throw Exception(
          'Failed to load weekly challenges: ${response.statusCode}');
    }
  }

  static Future<List<Map<String, dynamic>>> SuggestionList(
      String childId, limit, skip) async {
    final url = Uri.parse('${baseURL}api/getTopFollowers');

    final requestBody = {"childId": childId, "limit": limit, "skip": skip};

    print('📤 API URL: $url');
    print('📦 Request Body: ${jsonEncode(requestBody)}');

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(requestBody),
    );

    print('📥 Status Code: ${response.statusCode}');
    print('📥 Response Body: ${response.body}');

    if (response.statusCode == 200) {
      final jsonResponse = jsonDecode(response.body);
      if (jsonResponse['success'] == true) {
        return List<Map<String, dynamic>>.from(jsonResponse['data']);
      }
    }
    return [];
  }

  ///running as single api
  static Future<Map<String, dynamic>> createRunning({
    required String childId,
    required String parentId,
    required String date,
    required String startTime,
    required String distance,
    required String steps,
    required String endTime,
    String socialMediaLink = "",
    required String isPosted,
    required String localId,
    required List mappingPoint,
    required String postImage,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse("${baseURL}running/create"),
            headers: {
              "Content-Type": "application/json",
              // Add authorization if needed:
              // "Authorization": "Bearer ${Services.pref.getString('token')}",
            },
            body: jsonEncode({
              "childId": childId,
              "parentId": parentId,
              "date": date,
              "startTime": startTime,
              "distance": distance,
              "steps": steps,
              "endTime": endTime,
              "socialMediaLink": socialMediaLink,
              "isPosted": isPosted,
              "postImage": postImage,
              "mappingPoint": jsonEncode(mappingPoint),
              "localId": localId
            }),
          )
          .timeout(const Duration(seconds: 30));
      print("${baseURL}running/create");
      print(jsonEncode({
        "childId": childId,
        "parentId": parentId,
        "date": date,
        "startTime": startTime,
        "distance": distance,
        "steps": steps,
        "endTime": endTime,
        "socialMediaLink": socialMediaLink,
        "isPosted": isPosted,
        "postImage": postImage,
        "mappingPoint": jsonEncode(mappingPoint),
        "localId": localId
      }).toString());
      print(
          "API Response - Status: ${response.statusCode}, Body: ${response.body}");
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200) {
        if (data['success'] == true) {
          return data;
        } else {
          throw Exception(data['message'] ?? "Failed to end challenge");
        }
      } else {
        throw Exception(
          data['message'] ??
              "HTTP ${response.statusCode}: ${response.reasonPhrase}",
        );
      }
    } on TimeoutException {
      throw Exception("Request timed out. Please try again.");
    } on SocketException {
      throw Exception("Network error. Check your connection.");
    } on FormatException {
      throw Exception("Invalid server response.");
    } catch (e) {
      throw Exception("Failed to end run: ${e.toString()}");
    }
  }

  static Future<Map<String, dynamic>> createCycling({
    required String childId,
    required String parentId,
    required String date,
    required String startTime,
    required String distance,
    required String steps,
    required String endTime,
    String socialMediaLink = "",
    required String isPosted,
    required String localId,
    required List mappingPoint,
    required String postImage,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse("${baseURL}running/create"),
            headers: {
              "Content-Type": "application/json",
              // Add authorization if needed:
              // "Authorization": "Bearer ${Services.pref.getString('token')}",
            },
            body: jsonEncode({
              "challengeType": "Cycling",
              "childId": childId,
              "parentId": parentId,
              "date": date,
              "startTime": startTime,
              "distance": distance,
              "steps": steps,
              "endTime": endTime,
              "socialMediaLink": socialMediaLink,
              "isPosted": isPosted,
              "postImage": postImage,
              "mappingPoint": jsonEncode(mappingPoint),
              "localId": localId
            }),
          )
          .timeout(const Duration(seconds: 30));
      print("${baseURL}running/create");
      print(jsonEncode({
        "childId": childId,
        "parentId": parentId,
        "date": date,
        "startTime": startTime,
        "distance": distance,
        "steps": steps,
        "endTime": endTime,
        "socialMediaLink": socialMediaLink,
        "isPosted": isPosted,
        "postImage": postImage,
        "mappingPoint": jsonEncode(mappingPoint),
        "localId": localId
      }).toString());
      print(
          "API Response - Status: ${response.statusCode}, Body: ${response.body}");
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200) {
        if (data['success'] == true) {
          return data;
        } else {
          throw Exception(data['message'] ?? "Failed to end challenge");
        }
      } else {
        throw Exception(
          data['message'] ??
              "HTTP ${response.statusCode}: ${response.reasonPhrase}",
        );
      }
    } on TimeoutException {
      throw Exception("Request timed out. Please try again.");
    } on SocketException {
      throw Exception("Network error. Check your connection.");
    } on FormatException {
      throw Exception("Invalid server response.");
    } catch (e) {
      throw Exception("Failed to end run: ${e.toString()}");
    }
  }

  static Future<Map<String, dynamic>> deleteRunning(
    String localId,
    String childId,
  ) async {
    try {
      final response = await http
          .post(
            Uri.parse("${baseURL}running/deleteByLocalId"),
            headers: {
              "Content-Type": "application/json",
              // Add authorization if needed:
              // "Authorization": "Bearer ${Services.pref.getString('token')}",
            },
            body: jsonEncode({"localId": localId, "childId": childId}),
          )
          .timeout(const Duration(seconds: 30));
      print("${baseURL}running/deleteByLocalId");
      print(jsonEncode({"localId": localId, "childId": childId}).toString());
      print(
          "API Response - Status: ${response.statusCode}, Body: ${response.body}");
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200) {
        if (data['success'] == true) {
          return data;
        } else {
          throw Exception(data['message'] ?? "Failed to end challenge");
        }
      } else {
        throw Exception(
          data['message'] ??
              "HTTP ${response.statusCode}: ${response.reasonPhrase}",
        );
      }
    } on TimeoutException {
      throw Exception("Request timed out. Please try again.");
    } on SocketException {
      throw Exception("Network error. Check your connection.");
    } on FormatException {
      throw Exception("Invalid server response.");
    } catch (e) {
      throw Exception("Failed to end run: ${e.toString()}");
    }
  }

  static Future<Map<String, dynamic>> updateStatus(
    String localId,
    String childId,
  ) async {
    try {
      final response = await http
          .post(
            Uri.parse("${baseURL}running/ChangePostStatus"),
            headers: {
              "Content-Type": "application/json",
              // Add authorization if needed:
              // "Authorization": "Bearer ${Services.pref.getString('token')}",
            },
            body: jsonEncode({
              "childId": childId,
              "localId": localId,
              "status": "Posted", //"Draft", "Posted "
            }),
          )
          .timeout(const Duration(seconds: 30));
      print("${baseURL}running/ChangePostStatus");
      print(jsonEncode({
        "childId": childId,
        "localId": localId,
        "status": "Posted", //"Draft", "Posted "
      }).toString());
      print(
          "API Response - Status: ${response.statusCode}, Body: ${response.body}");
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200) {
        if (data['success'] == true) {
          return data;
        } else {
          throw Exception(data['message'] ?? "Failed to end challenge");
        }
      } else {
        throw Exception(
          data['message'] ??
              "HTTP ${response.statusCode}: ${response.reasonPhrase}",
        );
      }
    } on TimeoutException {
      throw Exception("Request timed out. Please try again.");
    } on SocketException {
      throw Exception("Network error. Check your connection.");
    } on FormatException {
      throw Exception("Invalid server response.");
    } catch (e) {
      throw Exception("Failed to end run: ${e.toString()}");
    }
  }

  static Future<Map<String, dynamic>> updateChallengeStatus(
    String id,
    String childId,
  ) async {
    try {
      final response = await http
          .post(
            Uri.parse("${baseURL}challenge/changePostStatus"),
            headers: {
              "Content-Type": "application/json",
              // Add authorization if needed:
              // "Authorization": "Bearer ${Services.pref.getString('token')}",
            },
            body: jsonEncode({
              "childid": childId,
              "id": id, // if Running id
              "status": "Posted", //"Draft", "Posted "
              "isRunning": false // Running Id ? true : false
            }),
          )
          .timeout(const Duration(seconds: 30));
      print("${baseURL}challenge/changePostStatus");
      print(jsonEncode({
        "childid": childId,
        "id": id, // if Running id
        "status": "Posted", //"Draft", "Posted "
        "isRunning": false // Running Id ? true : false
      }).toString());
      print(
          "API Response - Status: ${response.statusCode}, Body: ${response.body}");
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200) {
        if (data['success'] == true) {
          return data;
        } else {
          throw Exception(data['message'] ?? "Failed to end challenge");
        }
      } else {
        throw Exception(
          data['message'] ??
              "HTTP ${response.statusCode}: ${response.reasonPhrase}",
        );
      }
    } on TimeoutException {
      throw Exception("Request timed out. Please try again.");
    } on SocketException {
      throw Exception("Network error. Check your connection.");
    } on FormatException {
      throw Exception("Invalid server response.");
    } catch (e) {
      throw Exception("Failed to end run: ${e.toString()}");
    }
  }

//   static Future<Map<String, dynamic>> fetchAllFollowingPosts({required String childId,}) async {
//     try {
//       final response = await http.post(
//         Uri.parse('$baseURL/challenge/getAllFollowingPost'),
//         headers: {'Content-Type': 'application/json'},
//         body: jsonEncode({'childId': childId}),
//       );
// print("$baseURL/challenge/getAllFollowingPost");
// print(jsonDecode(response.body).toString());
//       if (response.statusCode == 200) {
//         return jsonDecode(response.body);
//       } else {
//         return {
//           'success': false,
//           'message': 'Failed to fetch posts: ${response.statusCode}',
//         };
//       }
//     } catch (e) {
//       return {
//         'success': false,
//         'message': 'Error fetching posts: $e',
//       };
//     }
//   }
  /// above correrct feed fetch code
  static Future<Map<String, dynamic>> fetchAllFollowingPosts({
    required String childId,
    int skip = 0,
    int limit = 10,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseURL/challenge/getAllFollowingPost'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'childId': childId,
          'skip': skip,
          'limit': limit,
        }),
      );
      print("$baseURL/challenge/getAllFollowingPost");
      print(jsonDecode(response.body).toString());
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {
          'success': false,
          'message': 'Failed to fetch posts: ${response.statusCode}',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error fetching posts: $e',
      };
    }
  }

  static Future<Map<String, dynamic>> likePost({
    required String id,
    required String childId,
    required bool isRunning,
  }) async {
    final url = Uri.parse('${baseURL}challenge/likePost');

    print("🔹 Sending LIKE request");
    print("➡️ URL: $url");
    print("➡️ Payload: { id: $id, childId: $childId, isRunning: $isRunning }");

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'id': id,
        'childId': childId,
        'isRunning': isRunning,
      }),
    );

    print("⬅️ Response Status: ${response.statusCode}");
    print("⬅️ Response Body: ${response.body}");

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      print("✅ Decoded JSON: $decoded");
      return decoded;
    } else {
      print("❌ Failed request: ${response.body}");
      throw Exception('Failed to toggle like: ${response.body}');
    }
  }


  // static Future<List<Map<String, dynamic>>> getViewrsPostsByStatus(String? userId,
  //     String status) async {
  //   final url = Uri.parse("${baseURL}challenge/getAllChallenges");
  //   print("📡 Fetching posts from: $url");
  //
  //   final response = await http.post(
  //     url,
  //     headers: {'Content-Type': 'application/json'},
  //     body: jsonEncode({
  //       "childId": userId,
  //       // "childId":"67d9205bac341573e3f8eda1",
  //       "challengeType": "",
  //       "status": status,
  //     }),
  //   );
  //
  //   print("🎯 Posts response: ${response.body}");
  //   print(
  //     "🎯 Posts encode: " +
  //         jsonEncode({
  //           "childId": controller.childId.value,
  //           "challengeType": "",
  //           "status": status,
  //         }),
  //   );
  //   if (response.statusCode == 200) {
  //     var body = json.decode(response.body);
  //
  //     if (body is Map && body['success'] == true && body['data'] is List) {
  //       return List<Map<String, dynamic>>.from(body['data']);
  //     } else {
  //       throw Exception("Invalid response structure");
  //     }
  //   } else {
  //     throw Exception(
  //         "Failed to load posts. Status code: ${response.statusCode}");
  //   }
  // }

  static Future<Map<String, dynamic>> getViewrsPostsByStatus(
      String? userId, String status) async {
    final url = Uri.parse("${baseURL}challenge/getAllChallenges");
    print("📡 Fetching viewer's posts from: $url");

    try {
      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              "childId": userId,
              "challengeType": "",
              "status": status,
            }),
          )
          .timeout(const Duration(seconds: 10));

      print("🎯 Viewer Posts response: ${response.body}");
      print("🎯 Request Payload: ${jsonEncode({
            "childId": userId,
            "challengeType": "",
            "status": status,
          })}");

      if (response.statusCode == 200) {
        if (response.body.isEmpty) {
          return {
            'success': false,
            'message': 'Empty response from server',
            'data': [],
          };
        }

        final body = json.decode(response.body);
        if (body['data'] != null && body['data'].isNotEmpty) {
          print(
              '🟢 First viewer post childInfo: ${body['data'][0]['childInfo']}');
        }

        if (body is Map<String, dynamic> &&
            body['success'] is bool &&
            body['data'] is List) {
          return body;
        } else {
          return {
            'success': false,
            'message': 'Invalid response structure',
            'data': [],
          };
        }
      } else {
        return {
          'success': false,
          'message':
              'Failed to load viewer posts. Status code: ${response.statusCode}',
          'data': [],
        };
      }
    } catch (e) {
      print("❌ Error in getViewrsPostsByStatus: $e");
      return {
        'success': false,
        'message': 'Error fetching viewer posts: ${e.toString()}',
        'data': [],
      };
    }
  }

  static Future<Map<String, dynamic>> getViewrsPosts(
      String? childId, String viewerId,
      {skip, limit}) async {
    final url = Uri.parse("${baseURL}challenge/getByviewerId");
    print("📡 Fetching viewer's posts from: $url");

    try {
      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              "childid": childId,
              "viewerId": viewerId,
              "skip": skip,
              "limit": limit,
            }),
          )
          .timeout(const Duration(seconds: 10));
      print("🎯 Request Payload: ${jsonEncode({
            "childid": childId,
            "viewerId": viewerId,
            "skip": skip,
            "limit": limit,
          })}");
      print("🎯 Viewer Posts response: ${response.body}");
      print("🎯 Request Payload: ${jsonEncode({
            "childid": childId,
            "viewerId": viewerId,
          })}");

      if (response.statusCode == 200) {
        if (response.body.isEmpty) {
          return {
            'success': false,
            'data': [],
          };
        }

        final body = json.decode(response.body);
        if (body['data'] != null && body['data'].isNotEmpty) {
          print(
              '🟢 First viewer post childInfo: ${body['data'][0]['childInfo']}');
        }

        if (body is Map<String, dynamic> &&
            body['success'] is bool &&
            body['data'] is List) {
          return body;
        } else {
          return {
            'success': false,
            'data': [],
          };
        }
      } else {
        return {
          'success': false,
          'data': [],
        };
      }
    } catch (e) {
      print("❌ Error in getViewrsPostsByStatus: $e");
      return {
        'success': false,
        'data': [],
      };
    }
  }

  static Future<List<Map<String, dynamic>>> getComments(String postId) async {
    try {
      final url = '${baseURL}comments/getBychallengeId/$postId';
      print('[DEBUG] Request URL: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
      );

      print('[DEBUG] Status Code: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['status'] == true) {
          return List<Map<String, dynamic>>.from(data['comments'] ?? []);
        } else {
          print('[DEBUG] API status was false');
          return [];
        }
      } else {
        throw Exception('Failed to fetch comments: ${response.statusCode}');
      }
    } catch (e) {
      print('[EXCEPTION] Error fetching comments: $e');
      rethrow;
    }
  }

  static Future<List<Map<String, dynamic>>> getLikedBY({
    required String childId,
    required String challengeId,
    required bool isRunning,
    required int skip,
    required int limit,
  }) async {
    try {
      final url = '${baseURL}challenge/getLikedByChallenges';
      print('[DEBUG] POST URL: $url');
      final body = {
        "childId": childId,
        "challengeId": challengeId,
        "isRunning": isRunning,
        "skip": skip,
        "limit": limit,
      };
      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      print('[DEBUG] Status Code: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true &&
            data['data'] is List &&
            data['data'].isNotEmpty) {
          return List<Map<String, dynamic>>.from(
              data['data'][0]['likedByUsers'] ?? []);
        } else {
          print('[DEBUG] API success was false or data is invalid');
          return [];
        }
      } else {
        throw Exception('Failed to fetch likedBy: ${response.statusCode}');
      }
    } catch (e) {
      print('[EXCEPTION] Error fetching likedBy: $e');
      rethrow;
    }
  }

  static String getFullImageUrl(String? imagePath) {
    if (imagePath == null || imagePath.isEmpty) return '';

    final cleanedPath =
        imagePath.startsWith('/') ? imagePath.substring(1) : imagePath;
    return '$baseURL$cleanedPath';
  }

  static Future<bool> postComment({
    required String postId,
    required String comment,
    required String childId,
    required String activity,
  }) async {
    try {
      final url = '${baseURL}comments/create';
      print('Posting comment to: $url');
      final body = {
        'childId': childId,
        'challengeId': postId,
        'comment': comment,
        'isRunning':
            activity == 'Running' || activity == 'Cycling' ? true : false,
      };
      print('Comment request body: $body');
      final response = await http.post(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(body),
      );
      print('Post comment response status: ${response.statusCode}');
      print('Post comment response body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return data['status'] == true;
      }
      return false;
    } catch (e) {
      print('Error posting comment: $e');
      rethrow;
    }
  }

  static Future<List<dynamic>> getViewersFollowersOrFollowings(
      Map<String, dynamic> input) async {
    try {
      print("📤 Sending request to /api/viewerFollowingList");
      print("🔸 Input: $input");
      final response = await http.post(
        Uri.parse('${baseURL}api/viewerFollowingList'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(input),
      );

      print("📥 Response Status Code: ${response.statusCode}");
      print("📥 Response Body: ${response.body}");

      final Map<String, dynamic> result = jsonDecode(response.body);

      if (response.statusCode == 200 && result['success'] == true) {
        print("✅ Success: Data fetched");
        print("📦 Data: ${result['data']}");
        return result['data'];
      } else {
        print("⚠️ Failure: ${result['message'] ?? 'Unknown error'}");
        throw Exception(
            'Failed to load data: ${result['message'] ?? 'Unknown error'}');
      }
    } catch (e) {
      print("❌ Error in getFollowersOrFollowings: $e");
      return [];
    }
  }

  static Future<Map<String, dynamic>> checkUniqueUsername(
      String username) async {
    try {
      final response = await http.post(
        Uri.parse('$baseURL/api/uniqueUsername'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          "username": username,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception("Failed to check username: ${response.statusCode}");
      }
    } catch (e) {
      print("Error checking username: $e");
      return {
        "success": false,
        "message": "Error checking username availability",
      };
    }
  }

  static Future<List<Map<String, dynamic>>> getWeekWiseWaterIntake({
    required String childId,
    required String startDate,
    required String endDate,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseURL/getByDate'),
        body: jsonEncode({
          'childId': childId,
          'startDate': startDate,
          'endDate': endDate,
        }),
        headers: {'Content-Type': 'application/json'},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          return List<Map<String, dynamic>>.from(data['data']).map((record) {
            return {
              'date': record['createdAt'].substring(0, 10),
              // Extract date (yyyy-MM-dd)
              'totalIntake': record['TotalInTake'] ?? 0,
              'watertarget': record['watertarget'] ?? 2905,
              // Default to 2905 if not provided
            };
          }).toList();
        }
      }
      return [];
    } catch (e) {
      print('Error fetching week-wise water intake: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getWeeklyReport(
      String childId) async {
    final url = Uri.parse('${baseURL}/water/getWeeklyReport');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'childId': childId}),
    );

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      if (body['success'] == true && body['data'] != null) {
        return List<Map<String, dynamic>>.from(body['data']);
      } else {
        throw Exception('Failed to load water intake history');
      }
    } else {
      throw Exception('Server error: ${response.statusCode}');
    }
  }

  static Future<Map<String, dynamic>> getFollowCounts(String childId) async {
    // Return cached data if it's fresh (less than 5 minutes old)
    if (_followCountsCache[childId] != null &&
        _lastFollowCountsUpdate != null &&
        DateTime.now().difference(_lastFollowCountsUpdate!) <
            Duration(minutes: 5)) {
      return _followCountsCache[childId]!;
    }

    try {
      final response = await http.post(
        Uri.parse("$baseURL/api/getFollowersCount"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"childId": childId}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _followCountsCache[childId] = data;
        _lastFollowCountsUpdate = DateTime.now();
        return data;
      }
      throw Exception("Failed to fetch follow counts");
    } catch (e) {
      // Return cached data even if stale when offline
      if (_followCountsCache[childId] != null) {
        return _followCountsCache[childId]!;
      }
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> changeWaterIntake({
    required String childId,
    required int waterintake,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${baseURL}api/changeWaterIntake'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'childId': childId,
          'waterintake': waterintake,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to update water intake target');
      }
    } catch (e) {
      throw Exception('Error updating water intake target: $e');
    }
  }

  static Future<Map<String, dynamic>> createCategory({
    required String categoryName,
    required String childId,
    required String parentId,
    required String challengeBy,
    String description = '',
  }) async {
    final url = Uri.parse('${baseURL}customizedChallenge/createCategory');
    final requestBody = {
      "categoryName": categoryName,
      "childId": childId,
      "parentId": parentId,
      "challengeBy": challengeBy,
      "description": description,
    };
    print('Request Body: ${jsonEncode(requestBody)}');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(requestBody),
    );

    print('Raw Response: ${response.body}');
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception("Failed to create category");
    }
  }

  //creation of the category id
  static Future<Map<String, dynamic>> getByCategoryId(String categoryId) async {
    final url = Uri.parse('${baseURL}/customizedChallenge/getByCategoryId');

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({"categoryId": categoryId}),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception("Failed to fetch category data");
    }
  }

  static Future<List<Map<String, dynamic>>> getCustomizedChallengesByChildId(
      String childId) async {
    final url = Uri.parse('${baseURL}customizedChallenge/getBychildId');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({"childId": childId}),
      );

      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body);
        if (jsonResponse['success'] == true) {
          List data = jsonResponse['data'];
          return List<Map<String, dynamic>>.from(data);
        } else {
          throw Exception("API success false");
        }
      } else {
        throw Exception("Failed to load customized challenges");
      }
    } catch (e) {
      print("Error in getCustomizedChallengesByChildId: $e");
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> createCountChallenge({
    required String challengeCategoryId,
    required String childId,
    required int count,
    String? localId,
    String? postImage,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${Services.baseURL}/customizedChallenge/createChallenge'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${Services.pref.getString('token')}',
        },
        body: jsonEncode({
          'challengeCategoryId': challengeCategoryId,
          'challengeBy': 'count',
          'childId': childId,
          'count': count,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception(
            'Failed to create count challenge: ${response.statusCode}');
      }
    } catch (e) {
      print('Error creating count challenge: $e');
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> createTimerChallenge({
    required String challengeCategoryId,
    required String childId,
    required String timer,
    String? startTime,
    String? endTime,
    String? localId,
    String? postImage,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${Services.baseURL}/customizedChallenge/createChallenge'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${Services.pref.getString('token')}',
        },
        body: jsonEncode({
          'challengeCategoryId': challengeCategoryId,
          'challengeBy': 'timer',
          'childId': childId,
          'timer': timer,
          if (startTime != null) 'startTime': startTime,
          if (endTime != null) 'endTime': endTime,
          if (localId != null) 'localId': localId,
          if (postImage != null) 'postImage': postImage,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception(
            'Failed to create timer challenge: ${response.statusCode}');
      }
    } catch (e) {
      print('Error creating timer challenge: $e');
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> createMapChallenge({
    required String challengeCategoryId,
    required String childId,
    required double distance,
    int? steps,
    String? location,
    String? pace,
    String? startTime,
    String? endTime,
    List<Map<String, dynamic>>? mappingPoint,
    String? localId,
    String? postImage,
  }) async {
    try {
      // Prepare the request body
      final requestBody = {
        'challengeCategoryId': challengeCategoryId,
        'challengeBy': 'map',
        'childId': childId,
        'distance': distance,
        if (steps != null) 'steps': steps,
        if (location != null) 'location': location,
        if (pace != null) 'pace': pace,
        if (startTime != null) 'startTime': startTime,
        if (endTime != null) 'endTime': endTime,
        if (mappingPoint != null)
          'mappingPoint':
              jsonEncode(mappingPoint), // Convert array to JSON string
        if (localId != null) 'localId': localId,
        if (postImage != null) 'postImage': postImage,
      };

      // Print for debugging
      print('Request Body: ${jsonEncode(requestBody)}');

      final response = await http.post(
        Uri.parse('${Services.baseURL}customizedChallenge/createChallenge'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception(
            'Failed to create map challenge: ${response.statusCode}');
      }
    } catch (e) {
      print('Error creating map challenge: $e');
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> getcustomizedChallengeByCategoryId(
      Map<String, dynamic> input) async {
    try {
      final response = await http.post(
        Uri.parse('${baseURL}customizedChallenge/getchallengeByCategoryID'),
        headers: {
          'Content-Type': 'application/json',
          // 'Authorization': 'Bearer ${Services.pref.getString('token')}',
        },
        body: jsonEncode(input),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception(
            'Failed to fetch customized challenge history: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching customized challenge history: $e');
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> getCustomizedMaxAchievementCount(
      Map<String, dynamic> input) async {
    try {
      print('📤 Request to getMaxAchievement:');
      print('URL: ${baseURL}customizedChallenge/getMaxAchievement');
      print('Input: ${jsonEncode(input)}');

      final response = await http.post(
        Uri.parse('${baseURL}customizedChallenge/getMaxAchievemnet'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(input),
      );

      print('📥 Response status: ${response.statusCode}');
      print('📥 Response body: ${response.body}');

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed with status: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error in getCustomizedMaxAchievementCount: $e');
      rethrow;
    }
  }

  static Future<bool> updateProteinValue(String Id, double protein) async {
    try {
      final response = await http.post(
        Uri.parse('${baseURL}api/changeWaterIntake'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({"childId": Id, "proteinTarget": protein}),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 || response.statusCode == 201) {
        if (data['success'] == true) {
          return true;
        } else {
          return false;
        }
      } else {
        return false;
      }
    } catch (e) {
      print('Error updating values  : ${e.toString()}');
      return false;
    }
  }

  static Future<bool> updateProteinTarget(String Id) async {
    try {
      print("${baseURL}api/updateProteinTarget/${Id}");
      final response = await http.get(
        Uri.parse("${baseURL}api/updateProteinTarget/${Id}"),
        headers: {"Content-Type": "application/json"},
      ).timeout(const Duration(seconds: 30));

      print("Response status: ${response.statusCode}");
      print("Response body: ${response.body}");

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (data['success'] == true) {
          return true;
        } else {
          return false;
        }
      } else {
        return false;
      }
    } on TimeoutException {
      throw Exception(
          'Request timed out. Please check your internet connection');
    } on http.ClientException catch (e) {
      throw Exception('Network error: ${e.message}');
    } on FormatException {
      throw Exception('Invalid server response format');
    } catch (e) {
      throw Exception('Error updating protein  : ${e.toString()}');
    }
  }

  static Future<List> getLevelsByBMI1(
      int age, String Gender, bmiRange, childId) async {
    List list = [];
    var data = await httpPost(
      "${baseURL}report/getByChildId",
      jsonEncode({
        "Age": age,
        "Gender": Gender,
        "bmiRange": bmiRange,
        "childId": childId
      }),
    );
    print(
      "${baseURL}report/getByChildId" +
          jsonEncode({
            "Age": age,
            "Gender": Gender,
            "bmiRange": bmiRange,
            "childId": childId
          }),
    );
    data = jsonDecode(data);
    print(data);
    if (data["success"] == true &&
        data["data"] is List) {
      list = (data["data"] as List);
    }
    return list;
  }

  static Future<Map<String, dynamic>> deleteChallengeCategory({
    required String categoryId,
    required String deletedBy,
  }) async {
    // Debug print input parameters
    print('\n=== DELETE CATEGORY REQUEST STARTED ===');
    print('Category ID: $categoryId');
    print('Deleted By: $deletedBy');
    print('Endpoint: ${baseURL}customizedChallenge/deleteCategory');

    try {
      // Debug print request details
      final requestBody = jsonEncode({
        "categoryId": categoryId,
        "deletedBy": deletedBy,
      });
      print('Request Body: $requestBody');

      final stopwatch = Stopwatch()..start(); // Track request duration
      final response = await http.post(
        Uri.parse('${baseURL}customizedChallenge/deleteCategory'),
        headers: {
          'Content-Type': 'application/json',
          // Add authorization if needed:
          // 'Authorization': 'Bearer $token',
        },
        body: requestBody,
      );
      stopwatch.stop();

      // Debug print response details
      print('Response Status: ${response.statusCode}');
      print('Response Time: ${stopwatch.elapsedMilliseconds}ms');
      print('Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);

        // Debug print parsed response
        print('Parsed Response:');
        print('- Success: ${responseData['success']}');
        print('- Message: ${responseData['message']}');
        print('=== DELETE CATEGORY REQUEST COMPLETED ===\n');

        return {
          'success': responseData['success'] ?? false,
          'message': responseData['message'] ?? 'Category deleted successfully',
        };
      } else {
        // Enhanced error information
        final errorMsg =
            'Failed to delete category. Status: ${response.statusCode}';
        print('!!! ERROR: $errorMsg');
        print('Response Body: ${response.body}');
        print('=== DELETE CATEGORY REQUEST FAILED ===\n');

        throw Exception(errorMsg);
      }
    } catch (e, stackTrace) {
      // Detailed error logging
      print('!!! EXCEPTION OCCURRED !!!');
      print('Error Type: ${e.runtimeType}');
      print('Error Message: $e');
      print('Stack Trace: $stackTrace');
      print('=== DELETE CATEGORY REQUEST FAILED ===\n');

      throw Exception('Error deleting category: $e');
    }
  }
}

///Post
class Post {
  late String url, inoutObj;
  late List<String> files;

  Post(this.url, this.inoutObj, this.files);

  @override
  String toString() => "URL : $url\nPayload : $inoutObj\nFiles: $files";
}
