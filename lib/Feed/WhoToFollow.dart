import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../GetX/GetXController.dart';
import '../Services/Services.dart';
import '../viewersProfile/viewersProfilePage.dart';
import 'PeopleSuggessionPage.dart';

// Debouncer class to handle debouncing
class Debouncer {
  final Duration delay;
  Timer? _timer;

  Debouncer({required this.delay});

  void run(VoidCallback action) {
    _timer?.cancel(); // Cancel any existing timer
    _timer = Timer(delay, action); // Start new timer
  }

  void cancel() {
    _timer?.cancel();
  }
}

class WhoToFollowPage extends StatefulWidget {
  const WhoToFollowPage({super.key});

  @override
  State<WhoToFollowPage> createState() => _WhoToFollowPageState();
}

class _WhoToFollowPageState extends State<WhoToFollowPage> {
  final FoodController foodController = Get.put(FoodController());
  var currentChild = "";
  List<Map<String, dynamic>> users = [];
  late Debouncer _debouncer; // Debouncer instance

  @override
  void initState() {
    super.initState();
    _debouncer = Debouncer(delay: const Duration(milliseconds: 500)); // 500ms debounce delay
    fetchSuggestionList();
  }

  @override
  void dispose() {
    _debouncer.cancel(); // Clean up debouncer
    super.dispose();
  }

  Future<void> fetchSuggestionList() async {
    try {
      currentChild = foodController.childId.value;
      print("👶 Current Child ID: $currentChild");

      List<Map<String, dynamic>> response =
      await Services.SuggestionList(currentChild, 10, 0);

      if (response.isNotEmpty) {
        print("🟢 API Data Found: ${response}");
        setState(() {
          users = response.map((user) {
            return {...user, "isFollowing": user["isFollowing"] ?? false};
          }).toList();
        });
      } else {
        print("🟠 API returned an empty data list");
      }
    } catch (e) {
      print("❌ Error fetching suggestion list : $e");
    }
  }

  void removeUser(int index) {
    setState(() {
      users.removeAt(index);
    });
  }

  Future<void> toggleFollowStatus(int index) async {
    final user = users[index];
    final bool wasFollowing = user["isFollowing"] ?? false;

    // Optimistically update UI
    setState(() {
      users[index]["isFollowing"] = !wasFollowing;
    });

    final input = {
      "id":currentChild,
      "childId":  user["_id"],
      "status":"following",
    };

    try {
      final result = await Services.updateFollowingStatus(input);
      if (result.isEmpty) {
        setState(() {
          users[index]["isFollowing"]= wasFollowing;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to update follow status")),
        );
      }
    } catch (e) {
      setState(() {
        users[index]["isFollowing"]= wasFollowing;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to update follow status")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return users.isNotEmpty
        ?
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16,0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Suggested to Follow",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
              ),
              GestureDetector(
                onTap: (){
                  Get.to(()=>SuggestedFriendsPage());
                },
                child: Text(
                  "See All",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).primaryColor,
                  ),
                ),
              ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.fromLTRB(8, 8, 16,16),
          child: Row(
            children: List.generate(users.length, (index) {
              final user = users[index];
              return WhoToFollowCard(
                id:user["_id"]?? "",
                name: user['name'] ?? 'Unknown',
                description: user['followerscount']?.toString() ?? "0",
                imageUrl: user['image'] ?? "",
                isVerified: user['isVerified'] ?? false,
                isFollowing: user['isFollowing'] ?? false,
                onRemove: () => removeUser(index),
                onFollowToggle: () => _debouncer.run(() => toggleFollowStatus(index)),
              );
            }),
          ),
        ),
      ],
    )
        : const SizedBox();
  }
}

class WhoToFollowCard extends StatelessWidget {
  final String id;
  final String name;
  final String description;
  final String imageUrl;
  final bool isVerified;
  final bool isFollowing;
  final VoidCallback onRemove;
  final VoidCallback onFollowToggle;

  const WhoToFollowCard({
    super.key,
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.isVerified,
    required this.isFollowing,
    required this.onRemove,
    required this.onFollowToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height*0.268,
      width: 270,
      margin:  EdgeInsets.only(right: 16),
      padding:  EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:  Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          SizedBox(height: 12),
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ViewersProfilePage(
                    userId: id,
                    profileDetails: {},
                  ),
                ),
              );
            },
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(50),
                  child: Image.network(
                    "${Services.baseURL}${imageUrl}",
                    width: 100,
                    height: 100,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Image.asset(
                        'assets/profile.jpeg',
                        width: 100,
                        height: 100,
                        fit: BoxFit.cover,
                      );
                    },
                  ),
                ),
                if (isVerified)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Icon(Icons.verified, color: Colors.deepOrange, size: 20),
                  ),
              ],
            ),
          ),
          SizedBox(height: 8),
          Text(
            name,
            style:  TextStyle(
              fontSize: 16,
              color: Theme.of(context).primaryColor,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 0),
          Text(
            "Followers: $description",
            style:  TextStyle(fontSize: 14, color:Theme.of(context).primaryColor),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                height: 40,
                width: 100,
                decoration: BoxDecoration(
                  color: isFollowing ? Colors.transparent : Colors.green,
                  borderRadius: BorderRadius.circular(10),
                  border: isFollowing
                      ? Border.all(color: Colors.green, width: 2)
                      :  Border(),
                ),
                child: TextButton(
                  onPressed: onFollowToggle,
                  child: Text(
                    isFollowing ? "Following" : "Follow",
                    style: TextStyle(
                      color: isFollowing ? Colors.green : Colors.white,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 8),
              Container(
                height: 40,
                width: 100,
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.green, width: 2),
                ),
                child: TextButton(
                  onPressed: onRemove,
                  child: const Text(
                    "Remove",
                    style: TextStyle(color: Colors.green),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}