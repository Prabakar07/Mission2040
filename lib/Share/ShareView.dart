// import 'dart:convert';
// import 'package:cached_network_image/cached_network_image.dart';
// import 'package:dietplanner/BottomNavigation/BottomNavigation.dart';
// import 'package:dietplanner/UI/MobileNumber.dart';
// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import 'package:hive/hive.dart';
// import 'package:intl/intl.dart';
// import 'package:http/http.dart' as http;
//
// import '../Feed/PostModel.dart';
// import '../Feed/buildPostCardView.dart';
// import '../GetX/GetXController.dart';
// import '../Services/Services.dart';
//
//
// class ShareViewPage extends StatefulWidget {
//   final String postId;
//   final bool isRunning;
//   final bool showCommentsOnOpen;
//
//   const ShareViewPage({
//     super.key,
//     required this.postId,
//     required this.isRunning,
//     this.showCommentsOnOpen = false,
//   });
//
//   @override
//   _ShareViewPageState createState() => _ShareViewPageState();
// }
//
// class _ShareViewPageState extends State<ShareViewPage> with SingleTickerProviderStateMixin {
//   final FoodController foodController = Get.find<FoodController>();
//   Post1? post;
//   bool isLoading = true;
//   bool isLiking = false;
//   String? errorMessage;
//   List<Map<String, dynamic>> comments = [];
//   bool isCommentsLoading = false;
//   String? commentsErrorMessage;
//   final TextEditingController _commentController = TextEditingController();
//   bool _isSendingComment = false;
//   late AnimationController _overlayAnimationController;
//   List<List<String>> postImages = [[]]; // Initialize with one empty list
//   List<int> currentIndices = [0]; // Initialize with one element
//   List<PageController> pageControllers = [PageController()]; // Initialize with one controller
//
//   @override
//   void initState() {
//     super.initState();
//     _overlayAnimationController = AnimationController(
//       vsync: this,
//       duration: const Duration(milliseconds: 500),
//     );
//     _overlayAnimationController.addStatusListener((status) {
//       if (status == AnimationStatus.completed) {
//         _overlayAnimationController.reverse();
//       }
//     });
//     _fetchPostData().then((_) {
//       // Show comments after the post data is loaded and page is built
//       if (widget.showCommentsOnOpen) {
//         WidgetsBinding.instance.addPostFrameCallback((_) {
//           _showCommentsBottomSheet();
//         });
//       }
//     });
//   }
//
//   String getActiveChildId() {
//     final controllerId = foodController.childId.value;
//     if (controllerId != null && controllerId.trim().isNotEmpty) {
//       return controllerId;
//     }
//     return Services.pref.getString("lastChildId") ?? '';
//   }
//
//   Future<void> _fetchPostData() async {
//     setState(() {
//       isLoading = true;
//       errorMessage = null;
//     });
//
//     try {
//       final response = await http.post(
//         Uri.parse('${Services.baseURL}/challenge/getpostDataAndComments'),
//         headers: {'Content-Type': 'application/json'},
//         body: json.encode({
//           "challengeId": widget.postId,
//           "childId": getActiveChildId(),
//           "isRunning": widget.isRunning,
//         }),
//       );
//       print(json.encode({
//         "challengeId": widget.postId,
//         "childId": getActiveChildId(),
//         "isRunning": widget.isRunning,
//       }).toString());
//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         if (data['success'] == true && data['data'] != null && data['data'].isNotEmpty) {
//           setState(() {
//             post = Post1.fromJson(data['data'][0]);
//             // Ensure postImages is non-empty even if postImage is null
//             postImages = post!.postImage != null && post!.postImage!.isNotEmpty
//                 ? [[post!.postImage!]]
//                 : [[]];
//             // Align currentIndices and pageControllers
//             currentIndices = [0];
//             pageControllers = [PageController()];
//             isLoading = false;
//           });
//           final box = await Hive.openBox<Post1>('posts');
//           await box.put(widget.postId, post!);
//         } else {
//           Get.offAll(() => NovaLoginScreen());
//         }
//       } else {
//         Get.offAll(() => NovaLoginScreen());
//       }
//     } catch (e) {
//       setState(() {
//         // errorMessage = e.toString();
//         isLoading = false;
//       });
//       Get.offAll(() => NovaLoginScreen());
//     }
//   }
//
//   Future<void> _toggleLike(String postId, bool isLiked, String challengeType) async {
//     setState(() => isLiking = true);
//     final previousIsLiked = post!.isLiked;
//     final previousKudos = post!.kudos;
//     final previousLikedBy = List<String>.from(post!.likedByUsersUrl);
//
//     try {
//       final response = await Services.likePost(
//         id: postId,
//         childId: getActiveChildId(),
//         isRunning: challengeType == 'Running',
//       );
//
//       print(json.encode({
//         "postId": postId,
//         "childId": getActiveChildId(),
//         "isRunning": challengeType == 'Running',
//       }).toString());
//       if (response['success'] != true) {
//         throw Exception('Failed to toggle like: ${response['message']}');
//       }
//
//       final box = await Hive.openBox<Post1>('posts');
//       setState(() {
//         post = post!.copyWith(
//           isLiked: response['data']['isLiked'],
//           kudos: response['data']['likes'],
//           likedByUsersUrl: List<String>.from(
//               (response['data']['likedByUsers'] ?? []).map((user) => user['image'] ?? '')),
//         );
//       });
//       await box.put(postId, post!);
//     } catch (e) {
//       setState(() {
//         post = post!.copyWith(
//           isLiked: previousIsLiked,
//           kudos: previousKudos,
//           likedByUsersUrl: previousLikedBy,
//         );
//       });
//       Get.offAll(() => NovaLoginScreen());
//     } finally {
//       setState(() => isLiking = false);
//     }
//   }
//
//   void _onPageChanged(int postIndex, int pageIndex) {
//     setState(() {
//       currentIndices[postIndex] = pageIndex;
//     });
//   }
//
//   Future<void> _fetchComments() async {
//     try {
//       final fetchedComments = await Services.getComments(widget.postId);
//       print(
//           'CommentPage: Fetched ${fetchedComments.length} comments: $fetchedComments');
//       setState(() {
//         comments = fetchedComments;
//         isLoading = false;
//       });
//     } catch (e) {
//       print('CommentPage: Error fetching comments: $e');
//       setState(() {
//         isLoading = false;
//       });
//       Get.offAll(() => NovaLoginScreen());
//     }
//   }
//
//
//   Future<void> _postComment() async {
//     if (_commentController.text.trim().isEmpty) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('Please enter a comment')),
//       );
//       return;
//     }
//     setState(() => _isSendingComment = true);
//     try {
//       final success = await Services.postComment(
//         postId: widget.postId,
//         comment: _commentController.text.trim(),
//         childId: getActiveChildId(),
//         activity: post!.group,
//       );
//       if (success) {
//         _commentController.clear();
//         await _fetchComments();
//       } else {
//         Get.offAll(() => NovaLoginScreen());
//       }
//     } catch (e) {
//       Get.offAll(() => NovaLoginScreen());
//     } finally {
//       setState(() => _isSendingComment = false);
//     }
//   }
//
//   String _formatDateTimeString(String dateStr) {
//     try {
//       if (dateStr.contains('-') && dateStr.contains('T')) {
//         return DateFormat('MMM d, yyyy h:mm a').format(DateTime.parse(dateStr).toLocal());
//       }
//       final inputFormat = DateFormat('MMM d, yyyy h:mm a');
//       final date = inputFormat.parse(dateStr);
//       return DateFormat('MMM d, yyyy h:mm a').format(date.toLocal());
//     } catch (e) {
//       // print('Error parsing date: $dateStr, error: $e');
//       return dateStr;
//     }
//   }
//
//   String _formatDate(String dateStr) {
//     try {
//       DateTime date;
//       if (dateStr.contains('-') && dateStr.contains('T')) {
//         date = DateTime.parse(dateStr).toLocal();
//       } else {
//         final inputFormat = DateFormat('MMM d, yyyy h:mm a');
//         date = inputFormat.parse(dateStr).toLocal();
//       }
//       final now = DateTime.now();
//       final difference = now.difference(date);
//       if (difference.inSeconds < 60) return 'Just now';
//       if (difference.inMinutes < 60) return '${difference.inMinutes}m';
//       if (difference.inHours < 24) return '${difference.inHours}h';
//       if (difference.inDays < 7) return '${difference.inDays}d';
//       final weeks = (difference.inDays / 7).floor();
//       return '${weeks}w';
//     } catch (e) {
//       // print('Error parsing date: $dateStr, error: $e');
//       return dateStr;
//     }
//   }
//
//   Widget _buildAvatar(String? imageUrl) {
//     return CircleAvatar(
//       radius: 20,
//       backgroundColor: Colors.grey[200],
//       child: ClipOval(
//         child: imageUrl != null && imageUrl.isNotEmpty
//             ? CachedNetworkImage(
//           imageUrl: imageUrl,
//           fit: BoxFit.cover,
//           width: 40,
//           height: 40,
//           placeholder: (context, url) => const CircularProgressIndicator(strokeWidth: 1),
//           errorWidget: (context, url, error) => Image.asset(
//             'assets/profile.jpeg',
//             fit: BoxFit.cover,
//             width: 40,
//             height: 40,
//           ),
//         )
//             : Image.asset(
//           'assets/profile.jpeg',
//           fit: BoxFit.cover,
//           width: 40,
//           height: 40,
//         ),
//       ),
//     );
//   }
//
//   void _showCommentsBottomSheet() {
//
//     _fetchComments(); // Trigger comment fetching
//     showModalBottomSheet(
//       context: context,
//       isScrollControlled: true,
//       backgroundColor: Theme.of(context).scaffoldBackgroundColor,
//       shape: const RoundedRectangleBorder(
//         borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
//       ),
//       builder: (context) => DraggableScrollableSheet(
//         initialChildSize: 0.7,
//         minChildSize: 0.5,
//         maxChildSize: 0.9,
//         expand: false,
//         builder: (context, scrollController) => Column(
//           children: [
//             Container(
//               padding: const EdgeInsets.symmetric(vertical: 10),
//               decoration: BoxDecoration(
//                 border: Border(
//                   bottom: BorderSide(color: Colors.grey[300]!, width: 1),
//                 ),
//               ),
//               child: Row(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   Text(
//                     'Comments',
//                     style: TextStyle(
//                       fontSize: 18,
//                       fontWeight: FontWeight.bold,
//                       color: Theme.of(context).primaryColor,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//             Expanded(
//               child: isLoading
//                   ? _buildLoadingState()
//                   : errorMessage != null
//                   ? _buildErrorState()
//                   : _buildCommentList(),
//             ),
//             _buildCommentInput(),
//           ],
//         ),
//       ),
//     );
//   }
//   Widget _buildLoadingState() {
//     return Center(child: CircularProgressIndicator());
//   }
//   Widget _buildErrorState() {
//     return Center(
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           Text(
//             "Comment Again Sometimes.",
//             textAlign: TextAlign.center,
//             style: const TextStyle(color: Colors.red, fontSize: 16),
//           ),
//           const SizedBox(height: 16),
//           ElevatedButton(
//             onPressed: () {
//               setState(() {
//                 isLoading = true;
//                 errorMessage = null;
//               });
//               _fetchComments();
//             },
//             style: ElevatedButton.styleFrom(
//               backgroundColor: Theme.of(context).primaryColor,
//               foregroundColor: Colors.white,
//             ),
//             child: const Text('Retry'),
//           ),
//         ],
//       ),
//     );
//   }
//   Widget _buildCommentList() {
//     print('CommentPage: Building comment list with ${comments.length} comments');
//     return SingleChildScrollView(
//       child: Column(
//         children: [
//           if (comments.isEmpty) _buildEmptyState(),
//           if (comments.isNotEmpty)
//             ...comments.asMap().entries.map((entry) => _buildCommentItem(entry.value)).toList(),
//           // SizedBox(height: 80),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildCommentItem(Map<String, dynamic> comment) {
//     final child = comment['childId'] ?? {};
//     final imageUrl = Services.getFullImageUrl(child['image']?.toString());
//     final name = child['name']?.toString() ?? 'Anonymous';
//     final commentText = comment['comment']?.toString() ?? '';
//     final createdAt = comment['createdAt']?.toString() ?? '';
//
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 8.0),
//       child: ListTile(
//         leading: _buildAvatar(imageUrl),
//         title: Row(
//           children: [
//             Text(
//               name,
//               style: const TextStyle(
//                 fontSize: 14,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//             const SizedBox(width: 10),
//             const Icon(
//               Icons.circle,
//               size: 5,
//             ),
//             const SizedBox(width: 10),
//             Text(
//               _formatDate(createdAt),
//               style: TextStyle(
//                 color: Colors.grey[500],
//                 fontSize: 12,
//               ),
//             ),
//           ],
//         ),
//         subtitle: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text(
//               commentText,
//               style: TextStyle(
//                 fontSize: 14,
//                 color: Theme.of(context).primaryColor,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _buildEmptyState() {
//     return const Padding(
//       padding: EdgeInsets.all(16.0),
//       child: Center(
//           child: CircularProgressIndicator()
//       ),
//     );
//   }
//
//   Widget _buildCommentInput() {
//     return Container(
//       color: Colors.grey[900],
//       padding: const EdgeInsets.all(8.0),
//       child: SafeArea(
//         top: false,
//         child: Row(
//           children: [
//             Expanded(
//               child: TextField(
//                 controller: _commentController,
//                 decoration: InputDecoration(
//                   hintText: 'Write a comment...',
//                   hintStyle: TextStyle(color: Colors.grey[500]),
//                   border: OutlineInputBorder(
//                     borderRadius: BorderRadius.circular(20.0),
//                     borderSide: BorderSide.none,
//                   ),
//                   filled: true,
//                   fillColor: Colors.grey[800],
//                   contentPadding: const EdgeInsets.symmetric(
//                     horizontal: 16.0,
//                     vertical: 12.0,
//                   ),
//                 ),
//                 maxLines: 3,
//                 minLines: 1,
//                 keyboardType: TextInputType.multiline,
//               ),
//             ),
//             const SizedBox(width: 8.0),
//             IconButton(
//               onPressed: _isSendingComment ? null : _postComment,
//               icon: Icon(
//                 Icons.send,
//                 size: 35,
//                 color: _isSendingComment ? Colors.grey : Colors.white,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
//   @override
//   Widget build(BuildContext context) {
//     if (isLoading) {
//       return SafeArea(
//         bottom: true,
//         top: true,
//         child: Scaffold(
//           appBar: AppBar(
//             leading: IconButton(
//               icon: const Icon(Icons.home),
//               onPressed: () {
//                 final age = foodController.age.value;
//                 final gender = foodController.gender.value;
//                 final bmi = foodController.bmi.value;
//                 final childId = foodController.childId.value;
//
//                 final hasAllDetails = age != null &&
//                     gender != null &&
//                     bmi != null &&
//                     childId != null &&
//                     age.toString().isNotEmpty &&
//                     gender.toString().isNotEmpty &&
//                     bmi.toString().isNotEmpty &&
//                     childId.toString().isNotEmpty;
//
//                 if (hasAllDetails) {
//                   Get.offAll(() => BottomNavigation(
//                     age: age.toInt(),
//                     gender: gender.toString(),
//                     bmi: bmi.toString(),
//                     childId: childId.toString(),
//                   ));
//                 } else {
//                   Get.offAll(() => NovaLoginScreen());
//                 }
//               },
//             ),
//
//             title: Text('Post', style: TextStyle(color: Theme.of(context).primaryColor)),
//             backgroundColor: Theme.of(context).cardColor,
//             elevation: 0,
//             iconTheme: IconThemeData(color: Theme.of(context).primaryColor),
//           ),
//           body: const Center(child: CircularProgressIndicator(color: Colors.green)),
//         ),
//       );
//     }
//
//     if (errorMessage != null) {
//       return SafeArea(
//         bottom: true,
//         top: true,
//         child: Scaffold(
//           appBar: AppBar(
//             leading: IconButton(
//               icon: const Icon(Icons.home),
//               onPressed: () {
//                 final age = foodController.age.value;
//                 final gender = foodController.gender.value;
//                 final bmi = foodController.bmi.value;
//                 final childId = foodController.childId.value;
//
//                 final hasAllDetails = age != null &&
//                     gender != null &&
//                     bmi != null &&
//                     childId != null &&
//                     age.toString().isNotEmpty &&
//                     gender.toString().isNotEmpty &&
//                     bmi.toString().isNotEmpty &&
//                     childId.toString().isNotEmpty;
//
//                 if (hasAllDetails) {
//                   Get.offAll(() => BottomNavigation(
//                     age: age.toInt(),
//                     gender: gender.toString(),
//                     bmi: bmi.toString(),
//                     childId: childId.toString(),
//                   ));
//                 } else {
//                   Get.offAll(() => NovaLoginScreen());
//                 }
//               },
//             ),
//             title: Text('Post', style: TextStyle(color: Theme.of(context).primaryColor)),
//             backgroundColor: Theme.of(context).cardColor,
//             elevation: 0,
//             iconTheme: IconThemeData(color: Theme.of(context).primaryColor),
//           ),
//           body: Center(
//             child: Column(
//               mainAxisAlignment: MainAxisAlignment.center,
//               children: [
//                 Text(errorMessage!),
//                 const SizedBox(height: 20),
//                 ElevatedButton(
//                   onPressed: _fetchPostData,
//                   child: const Text('Retry'),
//                 ),
//               ],
//             ),
//           ),
//         ),
//       );
//     }
//
//     if (post == null) {
//       return SafeArea(
//         bottom: true,
//         top: true,
//         child: Scaffold(
//           appBar: AppBar(
//             leading: IconButton(
//               icon: const Icon(Icons.home),
//               onPressed: () {
//                 final age = foodController.age.value;
//                 final gender = foodController.gender.value;
//                 final bmi = foodController.bmi.value;
//                 final childId = foodController.childId.value;
//
//                 final hasAllDetails = age != null &&
//                     gender != null &&
//                     bmi != null &&
//                     childId != null &&
//                     age.toString().isNotEmpty &&
//                     gender.toString().isNotEmpty &&
//                     bmi.toString().isNotEmpty &&
//                     childId.toString().isNotEmpty;
//
//                 if (hasAllDetails) {
//                   Get.offAll(() => BottomNavigation(
//                     age: age.toInt(),
//                     gender: gender.toString(),
//                     bmi: bmi.toString(),
//                     childId: childId.toString(),
//                   ));
//                 } else {
//                   Get.offAll(() => NovaLoginScreen());
//                 }
//               },
//             ),
//             title: Text('Post', style: TextStyle(color: Theme.of(context).primaryColor)),
//             backgroundColor: Theme.of(context).cardColor,
//             elevation: 0,
//             iconTheme: IconThemeData(color: Theme.of(context).primaryColor),
//           ),
//           body: const Center(child: Text('Post not found')),
//         ),
//       );
//     }
//
//     return SafeArea(
//       bottom: true,
//       top: true,
//       child: Scaffold(
//         appBar: AppBar(
//           leading: IconButton(
//             onPressed: () {
//               if(foodController.age.toInt() != null &&
//                   foodController.gender.toString() != null &&
//                   foodController.bmi.toString() != null &&
//                   foodController.childId.toString() != null &&
//                   foodController.age.toString() != "" &&
//                   foodController.gender.toString() != "" &&
//                   foodController.bmi.toString() != "" &&
//                   foodController.childId.toString() != "" )
//               {
//                 Get.offAll(() => BottomNavigation(
//                     age: foodController.age.toInt(),
//                     gender: foodController.gender.toString(),
//                     bmi: foodController.bmi.toString(),
//                     childId: foodController.childId.toString()
//                 ));
//               }
//               else
//               {
//                 Get.offAll(() => NovaLoginScreen());
//               }
//
//             },
//             icon: Icon(Icons.home),
//           ),
//           title: Text('Post', style: TextStyle(color: Theme.of(context).primaryColor)),
//           backgroundColor: Theme.of(context).cardColor,
//           elevation: 0,
//           iconTheme: IconThemeData(color: Theme.of(context).primaryColor),
//         ),
//         body: SingleChildScrollView(
//           child: buildPostCard(
//             context: context,
//             post: post!,
//             postIndex: 0,
//             postImages: postImages,
//             currentIndices: currentIndices,
//             pageControllers: pageControllers,
//             overlayAnimationController: _overlayAnimationController,
//             toggleLike: _toggleLike,
//             showCommentsBottomSheet: _showCommentsBottomSheet,
//             onPageChanged: _onPageChanged,
//             updatePost: (updatedPost) {
//               setState(() {
//                 post = updatedPost;
//               });
//             },
//           ),
//         ),
//       ),
//     );
//   }
//
//   @override
//   void dispose() {
//     pageControllers.forEach((controller) => controller.dispose());
//     _commentController.dispose();
//     _overlayAnimationController.dispose();
//     super.dispose();
//   }
// }

import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dietplanner/BottomNavigation/BottomNavigation.dart';
import 'package:dietplanner/UI/MobileNumber.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;

import '../Feed/PostModel.dart';
import '../Feed/buildPostCardView.dart';
import '../GetX/GetXController.dart';
import '../Services/Services.dart';


class ShareViewPage extends StatefulWidget {
  final String postId;
  final bool isRunning;
  final bool showCommentsOnOpen;

  const ShareViewPage({
    super.key,
    required this.postId,
    required this.isRunning,
    this.showCommentsOnOpen = false,
  });

  @override
  _ShareViewPageState createState() => _ShareViewPageState();
}

class _ShareViewPageState extends State<ShareViewPage> with SingleTickerProviderStateMixin {
  final FoodController foodController = Get.find<FoodController>();
  Post1? post;
  bool isLoading = true;
  bool isLiking = false;
  String? errorMessage;
  List<Map<String, dynamic>> comments = [];
  bool isCommentsLoading = false;
  String? commentsErrorMessage;
  final TextEditingController _commentController = TextEditingController();
  bool _isSendingComment = false;
  late AnimationController _overlayAnimationController;
  List<List<String>> postImages = [[]]; // Initialize with one empty list
  List<int> currentIndices = [0]; // Initialize with one element
  List<PageController> pageControllers = [PageController()]; // Initialize with one controller

  @override
  void initState() {
    super.initState();
    _overlayAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _overlayAnimationController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _overlayAnimationController.reverse();
      }
    });
    _fetchPostData().then((_) {
      // Show comments after the post data is loaded and page is built
      if (widget.showCommentsOnOpen) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showCommentsBottomSheet();
        });
      }
    });
  }

  String getActiveChildId() {
    final controllerId = foodController.childId.value;
    if (controllerId != null && controllerId.trim().isNotEmpty) {
      return controllerId;
    }
    return Services.pref.getString("lastChildId") ?? '';
  }

  Future<void> _fetchPostData() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await http.post(
        Uri.parse('${Services.baseURL}/challenge/getpostDataAndComments'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          "challengeId": widget.postId,
          "childId": getActiveChildId(),
          "isRunning": widget.isRunning,
        }),
      );
      print(json.encode({
        "challengeId": widget.postId,
        "childId": getActiveChildId(),
        "isRunning": widget.isRunning,
      }).toString());
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null && data['data'].isNotEmpty) {
          setState(() {
            post = Post1.fromJson(data['data'][0]);
            // Ensure postImages is non-empty even if postImage is null
            postImages = post!.postImage != null && post!.postImage!.isNotEmpty
                ? [[post!.postImage!]]
                : [[]];
            // Align currentIndices and pageControllers
            currentIndices = [0];
            pageControllers = [PageController()];
            isLoading = false;
          });
          final box = await Hive.openBox<Post1>('posts');
          await box.put(widget.postId, post!);
        } else {
          Get.offAll(() => NovaLoginScreen());
        }
      } else {
        Get.offAll(() => NovaLoginScreen());
      }
    } catch (e) {
      setState(() {
        // errorMessage = e.toString();
        isLoading = false;
      });
      Get.offAll(() => NovaLoginScreen());
    }
  }

  Future<void> _toggleLike(String postId, bool isLiked, String challengeType) async {
    setState(() => isLiking = true);
    final previousIsLiked = post!.isLiked;
    final previousKudos = post!.kudos;
    final previousLikedBy = List<String>.from(post!.likedByUsersUrl);

    try {
      final response = await Services.likePost(
        id: postId,
        childId: getActiveChildId(),
        isRunning: challengeType == 'Running',
      );

      print(json.encode({
        "postId": postId,
        "childId": getActiveChildId(),
        "isRunning": challengeType == 'Running',
      }).toString());
      if (response['success'] != true) {
        throw Exception('Failed to toggle like: ${response['message']}');
      }

      final box = await Hive.openBox<Post1>('posts');
      setState(() {
        post = post!.copyWith(
          isLiked: response['data']['isLiked'],
          kudos: response['data']['likes'],
          likedByUsersUrl: List<String>.from(
              (response['data']['likedByUsers'] ?? []).map((user) => user['image'] ?? '')),
        );
      });
      await box.put(postId, post!);
    } catch (e) {
      setState(() {
        post = post!.copyWith(
          isLiked: previousIsLiked,
          kudos: previousKudos,
          likedByUsersUrl: previousLikedBy,
        );
      });
      Get.offAll(() => NovaLoginScreen());
    } finally {
      setState(() => isLiking = false);
    }
  }

  void _onPageChanged(int postIndex, int pageIndex) {
    setState(() {
      currentIndices[postIndex] = pageIndex;
    });
  }

  Future<void> _fetchComments() async {
    try {
      final fetchedComments = await Services.getComments(widget.postId);
      print(
          'CommentPage: Fetched ${fetchedComments.length} comments: $fetchedComments');
      setState(() {
        comments = fetchedComments;
        isLoading = false;
      });
    } catch (e) {
      print('CommentPage: Error fetching comments: $e');
      setState(() {
        isLoading = false;
      });
      Get.offAll(() => NovaLoginScreen());
    }
  }


  Future<void> _postComment() async {
    if (_commentController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a comment')),
      );
      return;
    }
    setState(() => _isSendingComment = true);
    try {
      final success = await Services.postComment(
        postId: widget.postId,
        comment: _commentController.text.trim(),
        childId: getActiveChildId(),
        activity: post!.group,
      );
      if (success) {
        _commentController.clear();
        await _fetchComments();
      } else {
        Get.offAll(() => NovaLoginScreen());
      }
    } catch (e) {
      Get.offAll(() => NovaLoginScreen());
    } finally {
      setState(() => _isSendingComment = false);
    }
  }

  String _formatDateTimeString(String dateStr) {
    try {
      if (dateStr.contains('-') && dateStr.contains('T')) {
        return DateFormat('MMM d, yyyy h:mm a').format(DateTime.parse(dateStr).toLocal());
      }
      final inputFormat = DateFormat('MMM d, yyyy h:mm a');
      final date = inputFormat.parse(dateStr);
      return DateFormat('MMM d, yyyy h:mm a').format(date.toLocal());
    } catch (e) {
      // print('Error parsing date: $dateStr, error: $e');
      return dateStr;
    }
  }

  String _formatDate(String dateStr) {
    try {
      DateTime date;
      if (dateStr.contains('-') && dateStr.contains('T')) {
        date = DateTime.parse(dateStr).toLocal();
      } else {
        final inputFormat = DateFormat('MMM d, yyyy h:mm a');
        date = inputFormat.parse(dateStr).toLocal();
      }
      final now = DateTime.now();
      final difference = now.difference(date);
      if (difference.inSeconds < 60) return 'Just now';
      if (difference.inMinutes < 60) return '${difference.inMinutes}m';
      if (difference.inHours < 24) return '${difference.inHours}h';
      if (difference.inDays < 7) return '${difference.inDays}d';
      final weeks = (difference.inDays / 7).floor();
      return '${weeks}w';
    } catch (e) {
      // print('Error parsing date: $dateStr, error: $e');
      return dateStr;
    }
  }

  Widget _buildAvatar(String? imageUrl) {
    return CircleAvatar(
      radius: 20,
      backgroundColor: Colors.grey[200],
      child: ClipOval(
        child: imageUrl != null && imageUrl.isNotEmpty
            ? CachedNetworkImage(
          imageUrl: imageUrl,
          fit: BoxFit.cover,
          width: 40,
          height: 40,
          placeholder: (context, url) => const CircularProgressIndicator(strokeWidth: 1),
          errorWidget: (context, url, error) => Image.asset(
            'assets/profile.jpeg',
            fit: BoxFit.cover,
            width: 40,
            height: 40,
          ),
        )
            : Image.asset(
          'assets/profile.jpeg',
          fit: BoxFit.cover,
          width: 40,
          height: 40,
        ),
      ),
    );
  }

  void _showCommentsBottomSheet() {

    _fetchComments(); // Trigger comment fetching
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Colors.grey[300]!, width: 1),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Comments',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: isLoading
                  ? _buildLoadingState()
                  : errorMessage != null
                  ? _buildErrorState()
                  : _buildCommentList(),
            ),
            _buildCommentInput(),
          ],
        ),
      ),
    );
  }
  Widget _buildLoadingState() {
    return Center(child: CircularProgressIndicator());
  }
  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            "Comment Again Sometimes.",
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.red, fontSize: 16),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              setState(() {
                isLoading = true;
                errorMessage = null;
              });
              _fetchComments();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
  Widget _buildCommentList() {
    print('CommentPage: Building comment list with ${comments.length} comments');
    return SingleChildScrollView(
      child: Column(
        children: [
          if (comments.isEmpty) _buildEmptyState(),
          if (comments.isNotEmpty)
            ...comments.asMap().entries.map((entry) => _buildCommentItem(entry.value)).toList(),
          // SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildCommentItem(Map<String, dynamic> comment) {
    final child = comment['childId'] ?? {};
    final imageUrl = Services.getFullImageUrl(child['image']?.toString());
    final name = child['name']?.toString() ?? 'Anonymous';
    final commentText = comment['comment']?.toString() ?? '';
    final createdAt = comment['createdAt']?.toString() ?? '';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: ListTile(
        leading: _buildAvatar(imageUrl),
        title: Row(
          children: [
            Text(
              name,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 10),
            const Icon(
              Icons.circle,
              size: 5,
            ),
            const SizedBox(width: 10),
            Text(
              _formatDate(createdAt),
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 12,
              ),
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              commentText,
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).primaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Padding(
      padding: EdgeInsets.all(16.0),
      child: Center(
          child: CircularProgressIndicator()
      ),
    );
  }

  Widget _buildCommentInput() {
    return Container(
      color: Colors.grey[900],
      padding: const EdgeInsets.all(8.0),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _commentController,
                decoration: InputDecoration(
                  hintText: 'Write a comment...',
                  hintStyle: TextStyle(color: Colors.grey[500]),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20.0),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: Colors.grey[800],
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 12.0,
                  ),
                ),
                maxLines: 3,
                minLines: 1,
                keyboardType: TextInputType.multiline,
              ),
            ),
            const SizedBox(width: 8.0),
            IconButton(
              onPressed: _isSendingComment ? null : _postComment,
              icon: Icon(
                Icons.send,
                size: 35,
                color: _isSendingComment ? Colors.grey : Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return SafeArea(
        top: true,
        bottom: true,
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.home),
              onPressed: () {
                final age = foodController.age.value;
                final gender = foodController.gender.value;
                final bmi = foodController.bmi.value;
                final childId = foodController.childId.value;

                final hasAllDetails = age != null &&
                    gender != null &&
                    bmi != null &&
                    childId != null &&
                    age.toString().isNotEmpty &&
                    gender.toString().isNotEmpty &&
                    bmi.toString().isNotEmpty &&
                    childId.toString().isNotEmpty;

                if (hasAllDetails) {
                  Get.offAll(() => BottomNavigation(
                    age: age.toInt(),
                    gender: gender.toString(),
                    bmi: bmi.toString(),
                    childId: childId.toString(),
                  ));
                } else {
                  Get.offAll(() => NovaLoginScreen());
                }
              },
            ),

            title: Text('Post', style: TextStyle(color: Theme.of(context).primaryColor)),
            backgroundColor: Theme.of(context).cardColor,
            elevation: 0,
            iconTheme: IconThemeData(color: Theme.of(context).primaryColor),
          ),
          body: const Center(child: CircularProgressIndicator(color: Colors.green)),
        ),
      );
    }

    if (errorMessage != null) {
      return SafeArea(
        top: true,
        bottom: true,
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.home),
              onPressed: () {
                final age = foodController.age.value;
                final gender = foodController.gender.value;
                final bmi = foodController.bmi.value;
                final childId = foodController.childId.value;

                final hasAllDetails = age != null &&
                    gender != null &&
                    bmi != null &&
                    childId != null &&
                    age.toString().isNotEmpty &&
                    gender.toString().isNotEmpty &&
                    bmi.toString().isNotEmpty &&
                    childId.toString().isNotEmpty;

                if (hasAllDetails) {
                  Get.offAll(() => BottomNavigation(
                    age: age.toInt(),
                    gender: gender.toString(),
                    bmi: bmi.toString(),
                    childId: childId.toString(),
                  ));
                } else {
                  Get.offAll(() => NovaLoginScreen());
                }
              },
            ),
            title: Text('Post', style: TextStyle(color: Theme.of(context).primaryColor)),
            backgroundColor: Theme.of(context).cardColor,
            elevation: 0,
            iconTheme: IconThemeData(color: Theme.of(context).primaryColor),
          ),
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(errorMessage!),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _fetchPostData,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (post == null) {
      return SafeArea(
        top: true,
        bottom: true,
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.home),
              onPressed: () {
                final age = foodController.age.value;
                final gender = foodController.gender.value;
                final bmi = foodController.bmi.value;
                final childId = foodController.childId.value;

                final hasAllDetails = age != null &&
                    gender != null &&
                    bmi != null &&
                    childId != null &&
                    age.toString().isNotEmpty &&
                    gender.toString().isNotEmpty &&
                    bmi.toString().isNotEmpty &&
                    childId.toString().isNotEmpty;

                if (hasAllDetails) {
                  Get.offAll(() => BottomNavigation(
                    age: age.toInt(),
                    gender: gender.toString(),
                    bmi: bmi.toString(),
                    childId: childId.toString(),
                  ));
                } else {
                  Get.offAll(() => NovaLoginScreen());
                }
              },
            ),
            title: Text('Post', style: TextStyle(color: Theme.of(context).primaryColor)),
            backgroundColor: Theme.of(context).cardColor,
            elevation: 0,
            iconTheme: IconThemeData(color: Theme.of(context).primaryColor),
          ),
          body: const Center(child: Text('Post not found')),
        ),
      );
    }

    return SafeArea(
      top: true,
      bottom: true,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            onPressed: () {
              if(foodController.age.toInt() != null &&
                  foodController.gender.toString() != null &&
                  foodController.bmi.toString() != null &&
                  foodController.childId.toString() != null &&
                  foodController.age.toString() != "" &&
                  foodController.gender.toString() != "" &&
                  foodController.bmi.toString() != "" &&
                  foodController.childId.toString() != "" )
              {
                Get.offAll(() => BottomNavigation(
                    age: foodController.age.toInt(),
                    gender: foodController.gender.toString(),
                    bmi: foodController.bmi.toString(),
                    childId: foodController.childId.toString()
                ));
              }
              else
              {
                Get.offAll(() => NovaLoginScreen());
              }

            },
            icon: Icon(Icons.home),
          ),
          title: Text('Post', style: TextStyle(color: Theme.of(context).primaryColor)),
          backgroundColor: Theme.of(context).cardColor,
          elevation: 0,
          iconTheme: IconThemeData(color: Theme.of(context).primaryColor),
        ),
        body: SingleChildScrollView(
          child: buildPostCard(
            context: context,
            post: post!,
            postIndex: 0,
            postImages: postImages,
            currentIndices: currentIndices,
            pageControllers: pageControllers,
            overlayAnimationController: _overlayAnimationController,
            toggleLike: _toggleLike,
            showCommentsBottomSheet: _showCommentsBottomSheet,
            onPageChanged: _onPageChanged,
            updatePost: (updatedPost) {
              setState(() {
                post = updatedPost;
              });
            },
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    pageControllers.forEach((controller) => controller.dispose());
    _commentController.dispose();
    _overlayAnimationController.dispose();
    super.dispose();
  }
}