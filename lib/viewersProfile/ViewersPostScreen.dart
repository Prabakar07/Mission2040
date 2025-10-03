import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dietplanner/Chat/shareToChatPage.dart';
import 'package:dietplanner/Services/Services.dart';
import 'package:dietplanner/viewersProfile/viewersProfilePage.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:like_button/like_button.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import '../Feed/LikesByPage.dart';
import '../Feed/MapPostViewPage.dart';
import '../Feed/PostModel.dart';
import '../Feed/commentPage.dart';
import '../GetX/GetXController.dart';

class ViewersPostScreen extends StatefulWidget {
  final String userId;
  const ViewersPostScreen({
    super.key,
    required this.userId,
  });

  @override
  State<ViewersPostScreen> createState() => _ViewersPostScreenState();
}

class _ViewersPostScreenState extends State<ViewersPostScreen>
    with TickerProviderStateMixin {
  var posts = <Post1>[].obs; // Reactive list for posts
  var groupedPosts = <String, List<Post1>>{}.obs; // Make groupedPosts reactive
  var postImages = <List<String>>[].obs;
  var pageControllers = <PageController>[].obs;
  var pageIndexNotifiers = <ValueNotifier<int>>[].obs;
  bool isRefreshing = false;
  String? errorMessage;
  bool initialLoading = true; // Initialize as true for initial fetch
  Timer? _debounceTimer;
  List<int> currentIndices = [];
  final FoodController foodController = Get.find<FoodController>();
  final ScrollController _scrollController = ScrollController();
  late AnimationController _overlayAnimationController;
  late Animation<double> _overlayScaleAnimation;
  late Animation<double> _overlayOpacityAnimation;
  String userText = "";

  bool hasMoreData = true;
  bool isFetchingMore = false;
  int pageNumber = 1;
  final int pageSize = 10;

  @override
  void initState() {
    super.initState();
    _overlayAnimationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 500),
    );
    _overlayScaleAnimation = Tween<double>(begin: 0.0, end: 1.5).animate(
      CurvedAnimation(
          parent: _overlayAnimationController, curve: Curves.easeOut),
    );
    _overlayOpacityAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
          parent: _overlayAnimationController,
          curve: Interval(0.5, 1.0, curve: Curves.easeIn)),
    );
    _overlayAnimationController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _overlayAnimationController.reverse();
      }
    });

    loadCachedPosts();
    fetchPosts();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 200 &&
          hasMoreData &&
          !isFetchingMore) {
        fetchPosts();
      }
    });
  }

  void loadCachedPosts() {
    final postBox = Hive.box<Post1>('postsBox');
    final cached = postBox.values.toList();
    if (cached.isNotEmpty) {
      posts.value = cached;
      _groupPosts();
      _initializeLists();
    }
  }

  void _groupPosts() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final startOfWeek = today.subtract(Duration(days: today.weekday - 1));
    final endOfWeek =
        startOfWeek.add(Duration(days: 6, hours: 23, minutes: 59, seconds: 59));

    final tempGroupedPosts = {
      'Today': <Post1>[],
      'This Week': <Post1>[],
      'Older': <Post1>[],
    };

    final formatter = DateFormat('MMM d, yyyy h:mm a');
    for (var post in posts) {
      try {
        final postDate = formatter.parse(post.dateTime ?? '');
        if (postDate.isAfter(today) || postDate.isAtSameMomentAs(today)) {
          tempGroupedPosts['Today']!.add(post);
        } else if (postDate.isAfter(startOfWeek) &&
            postDate.isBefore(endOfWeek)) {
          tempGroupedPosts['This Week']!.add(post);
        } else {
          tempGroupedPosts['Older']!.add(post);
        }
      } catch (e) {
        print('Error parsing date for post ${post.id}: $e');
        tempGroupedPosts['Older']!.add(post);
      }
    }

    for (var group in tempGroupedPosts.keys) {
      tempGroupedPosts[group]!.sort((a, b) {
        final dateA = DateFormat('MMM d, yyyy h:mm a').parse(a.dateTime ?? '');
        final dateB = DateFormat('MMM d, yyyy h:mm a').parse(b.dateTime ?? '');
        return dateB.compareTo(dateA);
      });
    }

    groupedPosts.value = tempGroupedPosts; // Update reactive groupedPosts
  }

  void _initializeLists() {
    if (posts.isEmpty) return;
    postImages.value = posts
        .map((post) => post.postImage != null && post.postImage!.isNotEmpty
            ? <String>[post.postImage!]
            : <String>[])
        .toList();
    pageControllers.value =
        List.generate(posts.length, (_) => PageController());
    pageIndexNotifiers.value =
        List.generate(posts.length, (_) => ValueNotifier<int>(0));
    currentIndices = List.generate(posts.length, (_) => 0);
  }

  Future<void> _onRefresh() async {
    try {
      setState(() {
        isRefreshing = true;
        pageNumber = 1;
        hasMoreData = true;
      });
      await fetchPosts(isRefresh: true);
    } catch (e) {
      print('Refresh error: $e');
    } finally {
      setState(() {
        isRefreshing = false;
      });
    }
  }

  Future<void> fetchPosts({bool isRefresh = false}) async {
    if (isFetchingMore) return;

    try {
      setState(() {
        isFetchingMore = true;
        if (isRefresh) {
          initialLoading = true;
          errorMessage = null;
        }
      });

      final response = await Services.getViewrsPosts(
        widget.userId,
        foodController.childId.value,
        skip: (pageNumber - 1) * pageSize,
        limit: pageSize,
      );

      if (response['success'] != true) {
        throw Exception(response['message'] ?? 'Failed to fetch posts');
      }

      final List<dynamic> postList = response['data'] ?? [];

      if (isRefresh) {
        posts.clear();
      }

      if (postList.isEmpty) {
        setState(() {
          hasMoreData = false;
        });
        return;
      }

      final newPosts = postList.map((json) {
        if (json['_id'] == null) {
          throw FormatException('Post missing ID');
        }
        return Post1.fromJson(json);
      }).toList();

      posts.addAll(newPosts);
      _groupPosts();
      _initializeLists();

      setState(() {
        if (!isRefresh) {
          pageNumber++;
        }
        hasMoreData = postList.length >= pageSize;
      });

      final postBox = Hive.box<Post1>('postsBox');
      if (isRefresh) {
        await postBox.clear();
      }
      await postBox.addAll(newPosts);
    } catch (e) {
      setState(() {
        errorMessage = e.toString();
      });
      print('Error fetching posts: $e');
    } finally {
      setState(() {
        initialLoading = false;
        isFetchingMore = false;
      });
    }
  }

  void debounce(Duration duration, VoidCallback callback) {
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    _debounceTimer = Timer(duration, callback);
  }

  Future<void> _toggleLike(
      String postId, bool isLiked, String challengeType) async {
    try {
      final response = await Services.likePost(
        id: postId,
        childId: foodController.childId.value,
        isRunning: challengeType == 'Running',
      );

      if (response['success'] != true)
        throw Exception('Failed to toggle like: ${response['message']}');

      if (response['data'] != null && response['data']['likes'] is int) {
        final newLikeCount = response['data']['likes'];
        final box = Hive.box<Post1>('postsBox'); // Fixed box name
        final post = box.get(postId);

        if (post != null) {
          final updatedPost =
              post.copyWith(kudos: newLikeCount, isLiked: isLiked);
          await box.put(postId, updatedPost);
        }

        final index = posts.indexWhere((post) => post.id == postId);
        if (index != -1) {
          posts[index] = posts[index].copyWith(
            kudos: newLikeCount,
            isLiked: isLiked,
          );
          _groupPosts(); // Update groupedPosts after like change
        }
      }
    } catch (e) {
      print('Error toggling like: $e');
    }
  }

  (String, String) _splitLabelValue(String? text) {
    if (text == null || text.isEmpty) return ('', '');
    final parts = text.split(' : ');
    return (parts.length == 2)
        ? (parts[0].trim(), parts[1].trim())
        : ('', text.trim());
  }

  Widget _buildPostCard(Post1 post, int postIndex) {
    final globalPostIndex = posts.indexWhere((p) => p.id == post.id);
    if (globalPostIndex == -1) return SizedBox.shrink();

    final (distanceLabel, distanceValue) = _splitLabelValue(post.distance);
    final (durationLabel, durationValue) = _splitLabelValue(post.duration);

    return Card(
      color: Theme.of(context).scaffoldBackgroundColor,
      margin: const EdgeInsets.only(bottom: 3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.all(18.0),
            child: GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ViewersProfilePage(
                      userId: post.postUserId ?? '',
                      profileDetails: {},
                    ),
                  ),
                );
              },
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 25,
                    backgroundImage:
                        post.avatarUrl != null && post.avatarUrl!.isNotEmpty
                            ? NetworkImage(post.avatarUrl!)
                            : const AssetImage('assets/profile.jpeg')
                                as ImageProvider,
                    onBackgroundImageError: post.avatarUrl != null
                        ? (exception, stackTrace) {
                            print('Failed to load avatar image: $exception');
                          }
                        : null,
                  ),
                  SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          post.name ?? 'Unknown',
                          style: TextStyle(
                            color: Theme.of(context).primaryColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        Row(
                          children: [
                            Text(
                              "${post.group ?? 'Unknown'} ",
                              style: TextStyle(
                                color: Theme.of(context)
                                    .primaryColor
                                    .withOpacity(0.7),
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              post.dateTime ?? 'Unknown time',
                              style: TextStyle(
                                color: Theme.of(context)
                                    .primaryColor
                                    .withOpacity(0.7),
                                fontSize: 13,
                              ),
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
          Padding(
            padding: EdgeInsets.fromLTRB(18.0, 0.0, 18.0, 0.0),
            child: Text(
              post.message ?? '',
              style: TextStyle(
                color: Theme.of(context).primaryColor,
                fontSize: 15,
                fontWeight: FontWeight.w300,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // SizedBox(height: 10),
          Padding(
            padding: EdgeInsets.fromLTRB(5.0, 0.0, 18.0, 0.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.all(18.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              distanceLabel,
                              style: TextStyle(
                                color: Color(0xFFFFD700),
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              distanceValue,
                              style: TextStyle(
                                color: Theme.of(context).primaryColor,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(width: 30),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              durationLabel,
                              style: TextStyle(
                                color: Color(0xFFFFD700),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              durationValue,
                              style: TextStyle(
                                color: Theme.of(context).primaryColor,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // SizedBox(height: 35),
          Obx(() {
            if (postImages[globalPostIndex].isNotEmpty) {
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => Mappostviewpage(post: post),
                    ),
                  );
                },
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 5.0),
                  child: IgnorePointer(
                    child: Container(
                      height: 200,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Stack(
                        children: [
                          PageView.builder(
                            controller: pageControllers[globalPostIndex],
                            itemCount: postImages[globalPostIndex].length,
                            onPageChanged: (i) {
                              setState(() {
                                currentIndices[globalPostIndex] = i;
                              });
                            },
                            itemBuilder: (context, pageIndex) {
                              String imageUrl =
                                  postImages[globalPostIndex][pageIndex];
                              if (imageUrl.contains('//api')) {
                                imageUrl =
                                    imageUrl.replaceFirst('//api', '/api');
                              }
                              return Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(0.0),
                                ),
                                child: CachedNetworkImage(
                                  imageUrl: imageUrl,
                                  fit: BoxFit.fitWidth,
                                  placeholder: (context, url) => Center(
                                    child: CircularProgressIndicator(
                                      color: Colors.green,
                                      strokeWidth: 2,
                                    ),
                                  ),
                                  errorWidget: (context, url, error) {
                                    print('Failed to load post image: $error');
                                    return Container(
                                      color: Colors.grey[300],
                                      child: const Center(
                                        child: Icon(
                                          Icons.broken_image,
                                          size: 50,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                          if (postImages[globalPostIndex].length > 1)
                            Positioned(
                              top: 8,
                              right: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color:
                                      Theme.of(context).scaffoldBackgroundColor,
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: Text(
                                  '${currentIndices[globalPostIndex] + 1}/${postImages[globalPostIndex].length}',
                                  style: TextStyle(
                                    color: Theme.of(context).primaryColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          if (postImages[globalPostIndex].length > 1)
                            Positioned(
                              bottom: 8,
                              left: 0,
                              right: 0,
                              child: Center(
                                child: AnimatedSmoothIndicator(
                                  activeIndex: currentIndices[globalPostIndex],
                                  count: postImages[globalPostIndex].length,
                                  effect: WormEffect(
                                    dotHeight: 8,
                                    dotWidth: 8,
                                    activeDotColor:
                                        Theme.of(context).primaryColor,
                                    dotColor: Theme.of(context)
                                        .primaryColor
                                        .withOpacity(0.3),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }
            return SizedBox.shrink();
          }),
          Padding(
            padding: EdgeInsets.fromLTRB(0.0, 0.0, 0.0, 15.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Row(
                      children: [
                        LikeButton(
                          size: 30,
                          isLiked: post.isLiked ?? false,
                          animationDuration: Duration(milliseconds: 2500),
                          circleColor: CircleColor(
                            start: Colors.redAccent.shade100,
                            end: Colors.redAccent.shade400,
                          ),
                          bubblesColor: BubblesColor(
                            dotPrimaryColor: Colors.red,
                            dotSecondaryColor: Colors.pinkAccent,
                          ),
                          likeBuilder: (bool isLiked) {
                            return Icon(
                              isLiked
                                  ? Icons.favorite
                                  : Icons.favorite_border_outlined,
                              color: isLiked
                                  ? Colors.red
                                  : Theme.of(context).primaryColor,
                              size: 30,
                            );
                          },
                          countBuilder:
                              (int? count, bool isLiked, String text) {
                            return Text(
                              text,
                              style: TextStyle(
                                color: isLiked ? Colors.green : Colors.grey,
                                fontWeight: FontWeight.bold,
                              ),
                            );
                          },
                          onTap: (bool isLiked) async {
                            final previousIsLiked = isLiked;
                            final previousKudos = post.kudos;
                            final previousLikedBy =
                                List<String>.from(post.likedByUsersUrl ?? []);
                            final currentUserAvatarUrl =
                                "${Services.baseURL}${foodController.image.value}"
                                    .replaceAll("//api", "/api");

                            if (currentUserAvatarUrl.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text('User avatar URL is empty')),
                              );
                              return previousIsLiked;
                            }

                            setState(() {
                              post.isLiked = !isLiked;
                              post.kudos =
                                  (post.kudos ?? 0) + (post.isLiked! ? 1 : -1);
                              if (post.isLiked!) {
                                if (!post.likedByUsersUrl!
                                    .contains(currentUserAvatarUrl)) {
                                  post.likedByUsersUrl!
                                      .insert(0, currentUserAvatarUrl);
                                }
                              } else {
                                post.likedByUsersUrl!
                                    .remove(currentUserAvatarUrl);
                              }
                            });

                            try {
                              await _toggleLike(
                                  post.id, post.isLiked!, post.group ?? '');
                            } catch (e) {
                              setState(() {
                                post.isLiked = previousIsLiked;
                                post.kudos = previousKudos;
                                post.likedByUsersUrl = previousLikedBy;
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text('Failed to toggle like: $e')),
                              );
                            }

                            return !isLiked;
                          },
                        ),
                        InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => LikesByPage(post: post),
                              ),
                            );
                          },
                          child: Text(
                            "  ${post.kudos ?? 0} likes",
                            style: TextStyle(
                                color: Theme.of(context).primaryColor,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => CommentPage(post: post),
                          ),
                        );
                      },
                      icon: Icon(
                        Icons.comment_bank_outlined,
                        color: Theme.of(context).primaryColor,
                        size: 25,
                      ),
                    ),
                    if (post.comments != null && post.comments! > 0)
                      Text(
                        post.comments == 1
                            ? "${post.comments}"
                            : "${post.comments}",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).primaryColor,
                        ),
                      ),
                  ],
                ),
                // IconButton(
                // icon: Icon(
                // Icons.share_outlined,
                // color: Theme.of(context).primaryColor,
                // size: 25,
                // ),
                // onPressed: () async {
                // String? userText;

                // await showModalBottomSheet(
                // context: context,
                // isScrollControlled: true,
                // shape: RoundedRectangleBorder(
                // borderRadius:
                // BorderRadius.vertical(top: Radius.circular(20)),
                // ),
                // builder: (context) {
                // return Padding(
                // padding: EdgeInsets.only(
                // bottom: MediaQuery.of(context).viewInsets.bottom,
                // top: 16,
                // left: 16,
                // right: 16,
                // ),
                // child: Column(
                // mainAxisSize: MainAxisSize.min,
                // children: [
                // Row(
                // children: [
                // Text(
                // "Add a message to share",
                // style: TextStyle(
                // fontSize: 18,
                // fontWeight: FontWeight.bold),
                // ),
                // ],
                // ),
                // SizedBox(height: 12),
                // TextField(
                // maxLines: 2,
                // onChanged: (value) => userText = value,
                // decoration: InputDecoration(
                // hintText: "Write something...",
                // border: OutlineInputBorder(
                // borderRadius: BorderRadius.circular(12),
                // ),
                // contentPadding: EdgeInsets.symmetric(
                // horizontal: 12, vertical: 10),
                // ),
                // ),
                // SizedBox(height: 16),
                // Row(
                // children: [
                // Expanded(
                // child: TextButton(
                // onPressed: () => Navigator.pop(context),
                // child: Text("Cancel"),
                // ),
                // ),
                // SizedBox(width: 8),
                // Expanded(
                // child: ElevatedButton(
                // onPressed: () {
                // Navigator.pop(context);
                // },
                // style: ElevatedButton.styleFrom(
                // padding:
                // EdgeInsets.symmetric(vertical: 14),
                // shape: RoundedRectangleBorder(
                // borderRadius:
                // BorderRadius.circular(12),
                // ),
                // ),
                // child: Text("Share"),
                // ),
                // ),
                // ],
                // ),
                // SizedBox(height: 16),
                // ],
                // ),
                // );
                // },
                // );

                // EasyLoading.show(status: "Please Wait...");
                // try {
                // String shareText = "🌟 Mission 2040 🌟\n\n"
                // "${post.name ?? 'Unknown'} completed a ${post.group ?? 'activity'}!\n"
                // "${post.distance ?? ''}\n"
                // "${post.duration ?? ''}\n"
                // "${post.type == "Running" || post.type == "Cycling" ? "${Services.shareUrl}share?id=${post.id}&isRunning=true" : "${Services.shareUrl}share?id=${post.id}"}";
                // if (userText != null && userText!.trim().isNotEmpty) {
                // shareText = "$userText\n\n$shareText";
                // }

                // if (post.postImage != null &&
                // post.postImage!.isNotEmpty) {
                // String imageUrl = post.postImage!;
                // if (imageUrl.contains('//api')) {
                // imageUrl = imageUrl.replaceFirst('//api', '/api');
                // }
                // final response = await http.get(Uri.parse(imageUrl));
                // if (response.statusCode == 200) {
                // final tempDir = await getTemporaryDirectory();
                // final file =
                // File('${tempDir.path}/post_image_${post.id}.jpg');
                // await file.writeAsBytes(response.bodyBytes);
                // EasyLoading.dismiss();
                // await Share.shareXFiles(
                // [XFile(file.path)],
                // text: shareText,
                // subject:
                // "Mission 2040 - ${post.name ?? 'Unknown'}'s ${post.group ?? 'Activity'}",
                // );
                // await file.delete();
                // } else {
                // EasyLoading.dismiss();
                // print(
                // 'Failed to download image: HTTP ${response.statusCode}');
                // await Share.share(
                // shareText,
                // subject:
                // "Mission 2040 - ${post.name ?? 'Unknown'}'s ${post.group ?? 'Activity'}",
                // );
                // }
                // } else {
                // EasyLoading.dismiss();
                // await Share.share(
                // shareText,
                // subject:
                // "Mission 2040 - ${post.name ?? 'Unknown'}'s ${post.group ?? 'Activity'}",
                // );
                // }
                // } catch (e) {
                // EasyLoading.dismiss();
                // print('Error during sharing: $e');
                // ScaffoldMessenger.of(context).showSnackBar(
                // SnackBar(content: Text('Failed to share: $e')),
                // );
                // }
                // },
                // ),
                IconButton(
                  icon: Icon(
                    CupertinoIcons.paperplane,
                    color: Theme.of(context).primaryColor,
                    size: 25,
                  ),
                  onPressed: () async {
                    await showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(20)),
                      ),
                      builder: (context) {
                        return Padding(
                          padding: EdgeInsets.only(
                            bottom: MediaQuery.of(context).viewInsets.bottom,
                            top: 16,
                            left: 16,
                            right: 16,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    "Add a message to share",
                                    style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                              SizedBox(height: 12),
                              TextField(
                                maxLines: 2,
                                onChanged: (value) => userText = value,
                                decoration: InputDecoration(
                                  hintText: "Write something...",
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  contentPadding: EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 10),
                                ),
                              ),
                              SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: Text("Cancel"),
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Center(
                                    child: Column(
                                      children: [
                                        ElevatedButton(
                                          onPressed: () async {
                                            Navigator.pop(context);
                                            EasyLoading.show(status: "Please Wait...");
                                            try {
                                              String shareText =
                                                  "🌟 Mission 2040 🌟\n\n"
                                                  "${post.name} completed a ${post.group} activity!\n"
                                                  "${post.distance}\n"
                                                  "${post.duration}\n"
                                                  "${post.type == "Running" || post.type == "Cycling" ? "${Services.shareUrl}share?id=${post.id}&isRunning=true" : ""}";

                                              if (userText != null && userText!.trim().isNotEmpty) {
                                                shareText = "$userText\n\n$shareText";
                                              }

                                              if (post.postImage != null && post.postImage!.isNotEmpty) {
                                                String imageUrl = post.postImage!;
                                                if (imageUrl.contains('//api')) {
                                                  imageUrl = imageUrl.replaceFirst('//api', '/api');
                                                }
                                                final response = await http.get(Uri.parse(imageUrl));
                                                if (response.statusCode == 200) {
                                                  final tempDir = await getTemporaryDirectory();
                                                  final file = File('${tempDir.path}/post_image_${post.id}.jpg');
                                                  await file.writeAsBytes(response.bodyBytes);

                                                  EasyLoading.dismiss();
                                                  await Share.shareXFiles(
                                                    [XFile(file.path)],
                                                    text: shareText,
                                                    subject: "Mission 2040 - ${post.name}'s ${post.group} Activity",
                                                  );

                                                  await file.delete();
                                                } else {
                                                  EasyLoading.dismiss();
                                                  await Share.share(
                                                    shareText,
                                                    subject: "Mission 2040 - ${post.name}'s ${post.group} Activity",
                                                  );
                                                }
                                              } else {
                                                EasyLoading.dismiss();
                                                await Share.share(
                                                  shareText,
                                                  subject: "Mission 2040 - ${post.name}'s ${post.group} Activity",
                                                );
                                              }
                                            } catch (e) {
                                              EasyLoading.dismiss();
                                              print('Error during sharing: $e');
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(content: Text('Failed to share: $e')),
                                              );
                                            }
                                          },
                                          style: ElevatedButton.styleFrom(
                                            shape: const CircleBorder(),
                                            padding: const EdgeInsets.all(16), // size of circle
                                          ),
                                          child: const Icon(
                                            Icons.share, // share icon
                                            size: 24,
                                          ),
                                        ),
                                        SizedBox(height: 4,),
                                        Text("share more")
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      children: [
                                        ElevatedButton(
                                          onPressed: () {
                                            Navigator.pop(context);
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (context) =>
                                                    ShareToChatPage(
                                                        post: post,
                                                        userText: userText!),
                                              ),
                                            );
                                          },
                                          style: ElevatedButton.styleFrom(
                                            shape: const CircleBorder(), // makes it round
                                            padding: const EdgeInsets.all(20),
                                          ),
                                          child: Icon(CupertinoIcons.paperplane),
                                        ),
                                        SizedBox(height: 4,),
                                        Text("send to")
                                      ],
                                    ),
                                  ),

                                ],
                              ),
                              SizedBox(height: 20),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _scrollController.dispose();
    for (var controller in pageControllers) {
      controller.dispose();
    }
    _overlayAnimationController.dispose();
    Hive.box<Post1>('postsBox').clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        backgroundColor: Theme.of(context).cardColor,
        appBar: AppBar(
          backgroundColor: Theme.of(context).cardColor,
          elevation: 0,
          title: Text(
            'Posts',
            style: GoogleFonts.poppins(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).primaryColor,
            ),
          ),
          leading: IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(
              Icons.arrow_back_ios,
              size: 20,
              color: Theme.of(context).primaryColor,
            ),
          ),
        ),
        body: RefreshIndicator(
          onRefresh: _onRefresh,
          child: Stack(
            children: [
              if (initialLoading)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 36.0),
                  child: Center(
                    child: SizedBox(
                      width: 60,
                      height: 60,
                      child: CircularProgressIndicator(
                        color: Colors.grey,
                        strokeWidth: 2,
                      ),
                    ),
                  ),
                )
              else
                Obx(() {
                  if (posts.isEmpty) {
                    return Center(child: Text("No posts found"));
                  }
                  return ListView.builder(
                    controller: _scrollController,
                    physics: AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.symmetric(horizontal: 0.0, vertical: 5),
                    itemCount: groupedPosts.length + (hasMoreData ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index >= groupedPosts.length) {
                        return Padding(
                          padding: EdgeInsets.symmetric(vertical: 36.0),
                          child: Center(
                            child: SizedBox(
                              width: 60,
                              height: 60,
                              child: CircularProgressIndicator(
                                color: Colors.grey,
                                strokeWidth: 2,
                              ),
                            ),
                          ),
                        );
                      }
                      final group = groupedPosts.keys.elementAt(index);
                      final groupPosts = groupedPosts[group]!;
                      if (groupPosts.isEmpty) return SizedBox.shrink();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: EdgeInsets.symmetric(
                                horizontal: 16, vertical: 18),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                group,
                                style: GoogleFonts.poppins(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.yellow.shade100,
                                ),
                              ),
                            ),
                          ),
                          ListView.builder(
                            shrinkWrap: true,
                            physics: NeverScrollableScrollPhysics(),
                            itemCount: groupPosts.length,
                            itemBuilder: (context, postIndex) {
                              final post = groupPosts[postIndex];
                              return _buildPostCard(post, postIndex);
                            },
                          ),
                        ],
                      );
                    },
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}
