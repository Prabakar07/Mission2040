
import 'package:dietplanner/Chat/shareToChatPage.dart';
import 'package:dietplanner/Profile/ProfilePage.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';
import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dietplanner/Services/Services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;
import 'package:like_button/like_button.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import '../Feed/LikesByPage.dart';
import '../Feed/MapPostViewPage.dart';
import '../Feed/PostModel.dart';
import '../Feed/commentPage.dart';
import '../GetX/GetXController.dart';

class PostDetailScreen extends StatefulWidget {
  const PostDetailScreen({super.key});

  static Future<void> clearCache() async {
    final postBox = await Hive.openBox<Post1>('postsBox');
    await postBox.clear();
    print("✅ PostDetailScreen Hive cache cleared");
  }

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen>
    with TickerProviderStateMixin {
  bool hasMoreData = true;
  bool isFetchingMore = false;
  int pageNumber = 1;
  final int pageSize = 3;
  String userText = "";

  var posts = <Post1>[].obs;
  Map<String, List<Post1>> groupedPosts = {
    'Today': [],
    'This Week': [],
    'Older': [],
  };
  var postImages = <List<String>>[].obs;
  var pageControllers = <PageController>[].obs;
  var pageIndexNotifiers = <ValueNotifier<int>>[].obs;
  bool isRefreshing = false;
  bool isInitialLoading = true;
  String? errorMessage;
  bool _isLiking = false;
  Timer? _debounceTimer;
  List<int> currentIndices = [];
  final FoodController foodController = Get.find<FoodController>();
  final ScrollController _scrollController = ScrollController();
  late AnimationController _overlayAnimationController;
  late Animation<double> _overlayScaleAnimation;
  late Animation<double> _overlayOpacityAnimation;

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
    _startSilentUpdateListener(); // Start silent updates

    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 200 &&
          hasMoreData &&
          !isFetchingMore &&
          !isInitialLoading) {
        fetchPosts();
      }
    });
  }

  void loadCachedPosts() {
    try {
      final postBox = Hive.box<Post1>('postsBox');
      final cached = postBox.values.toList();
      if (cached.isNotEmpty) {
        posts.value = cached;
        _groupPosts();
        _initializeLists();
      }
    } catch (e) {
      print('Error loading cached posts: $e');
      PostDetailScreen.clearCache();
      fetchPosts();
    } finally {
      setState(() => isInitialLoading = false);
    }
  }

  void _groupPosts() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final startOfWeek = today.subtract(Duration(days: today.weekday - 1));
    final endOfWeek =
    startOfWeek.add(Duration(days: 6, hours: 23, minutes: 59, seconds: 59));

    groupedPosts = {
      'Today': [],
      'This Week': [],
      'Older': [],
    };

    final formatter = DateFormat('MMM d, yyyy h:mm a');
    for (var post in posts) {
      try {
        final postDate = formatter.parse(post.dateTime);
        if (postDate.isAfter(today) || postDate.isAtSameMomentAs(today)) {
          groupedPosts['Today']!.add(post);
        } else if (postDate.isAfter(startOfWeek) &&
            postDate.isBefore(endOfWeek)) {
          groupedPosts['This Week']!.add(post);
        } else {
          groupedPosts['Older']!.add(post);
        }
      } catch (e) {
        print('Error parsing date for post ${post.id}: $e');
        groupedPosts['Older']!.add(post);
      }
    }

    // Sort each group by date (newest first)
    for (var group in groupedPosts.keys) {
      groupedPosts[group]!.sort((a, b) {
        try {
          final dateA = DateFormat('MMM d, yyyy h:mm a').parse(a.dateTime);
          final dateB = DateFormat('MMM d, yyyy h:mm a').parse(b.dateTime);
          return dateB.compareTo(dateA);
        } catch (e) {
          return 0;
        }
      });
    }
  }

  void _initializeLists() {
    if (posts.isEmpty) return;
    postImages.value = posts
        .map((post) => post.postImage != null &&
        post.postImage!.isNotEmpty &&
        (post.group.toLowerCase() == 'running' ||
            post.group.toLowerCase() == 'cycling')
        ? <String>[post.postImage!]
        : <String>[])
        .toList();
    pageControllers.value =
        List.generate(posts.length, (_) => PageController());
    pageIndexNotifiers.value =
        List.generate(posts.length, (_) => ValueNotifier<int>(0));
    currentIndices = List.generate(posts.length, (_) => 0);
  }

  Future<void> fetchPosts() async {
    if (isFetchingMore) return;

    try {
      setState(() {
        if (pageNumber == 1) {
          isInitialLoading = true;
        } else {
          isFetchingMore = true;
        }
      });

      if (pageNumber == 1) {
        EasyLoading.show(status: 'Loading posts...');
      }

      final response = await Services.getPostsByStatus(
        "Posted",
        skip: pageNumber,
        limit: pageSize,
      );

      print('API Response: $response');
      if (response['success'] != true) {
        throw Exception('Failed to load posts: ${response['message']}');
      }

      final List<dynamic> postList = response['data'] ?? [];
      final newPosts = postList.isNotEmpty
          ? postList.map((json) {
        if (json['_id'] == null) {
          throw FormatException('Invalid post data: missing _id');
        }
        return Post1.fromJson(json);
      }).toList()
          : <Post1>[];

      setState(() {
        if (pageNumber == 1) {
          posts.value = newPosts;
        } else {
          posts.addAll(newPosts);
        }
        hasMoreData = newPosts.isNotEmpty;

        if (hasMoreData) {
          pageNumber++;
        }

        _groupPosts();
        _initializeLists();

        final postBox = Hive.box<Post1>('postsBox');
        if (pageNumber == 1) {
          postBox.clear();
        }
        postBox.addAll(newPosts);
      });

      errorMessage = null;
    } catch (e) {
      errorMessage = 'Error: $e';
      setState(() {
        hasMoreData = false; // Stop trying to fetch more on error
      });
    } finally {
      setState(() {
        isInitialLoading = false;
        isFetchingMore = false;
      });
      EasyLoading.dismiss();
    }
  }

  void _startSilentUpdateListener() {
    Future.doWhile(() async {
      if (mounted) {
        try {
          final response = await Services.getPostsByStatus("Posted");
          print('Silent Update API Response: $response');
          if (response['success'] == true) {
            final List<dynamic> postList = response['data'] ?? [];
            final newPosts = postList.isNotEmpty
                ? postList.map((json) => Post1.fromJson(json)).toList()
                : <Post1>[];
            if (newPosts.length > posts.length) {
              posts.value = newPosts;
              _groupPosts();
              _initializeLists();
              final postBox = Hive.box<Post1>('postsBox');
              await postBox.clear();
              await postBox.addAll(newPosts);
            }
          }
        } catch (e) {
          print("Error in silent update: $e");
        }
      }
      await Future.delayed(Duration(minutes: 1));
      return true;
    });
  }

  Future<void> _onRefresh() async {
    setState(() {
      pageNumber = 1;
      hasMoreData = true;
      isRefreshing = true;
    });
    await fetchPosts();
    setState(() => isRefreshing = false);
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
        isRunning: challengeType.toLowerCase() == 'running' ||
            challengeType.toLowerCase() == 'cycling',
      );

      if (response['success'] != true) {
        throw Exception('Failed to toggle like: ${response['message']}');
      }

      if (response['data'] != null) {
        final newLikeCount = (response['data']['likes'] as num?)?.toInt() ?? 0;
        final newLikedByUsers = response['data']['likedByUsersUrl'] is List
            ? List<String>.from(
            response['data']['likedByUsersUrl'].map((e) => e.toString()))
            : <String>[];
        final currentUserAvatarUrl =
        "${Services.baseURL}${foodController.image.value}"
            .replaceAll("//api", "/api");
        final newIsLiked = newLikedByUsers.contains(currentUserAvatarUrl);

        final box = Hive.box<Post1>('postsBox');
        final post = box.get(postId);

        if (post != null) {
          final updatedPost = post.copyWith(
            kudos: newLikeCount,
            isLiked: newIsLiked,
            likedByUsersUrl: newLikedByUsers,
          );
          await box.put(postId, updatedPost);
        }

        setState(() {
          final index = posts.indexWhere((post) => post.id == postId);
          if (index != -1) {
            posts[index] = posts[index].copyWith(
              kudos: newLikeCount,
              isLiked: newIsLiked,
              likedByUsersUrl: newLikedByUsers,
            );
          }
        });
        _overlayAnimationController.forward();
      }
    } catch (e) {
      print('Error toggling like: $e');
      EasyLoading.showError('Failed to toggle like: $e');
    } finally {
      EasyLoading.dismiss();
    }
  }

  static String? _formatUrl(dynamic url) {
    if (url == null || url.toString().isEmpty) return null;
    final urlStr = url.toString();
    if (urlStr.startsWith('http')) return urlStr;
    final base = Services.baseURL.endsWith('/')
        ? Services.baseURL.substring(0, Services.baseURL.length - 1)
        : Services.baseURL;
    return '$base${urlStr.startsWith('/') ? urlStr : '/$urlStr'}';
  }

  (String, String) _splitLabelValue(String text) {
    final parts = text.split(' : ');
    return (parts.length == 2)
        ? (parts[0].trim(), parts[1].trim())
        : ('', text.trim());
  }

  Widget _buildPostCard(Post1 post, int postIndex) {
    assert(postIndex >= 0 && postIndex < postImages.length,
    'Invalid postIndex: $postIndex for postImages length: ${postImages.length}');
    final (distanceLabel, distanceValue) = _splitLabelValue(post.distance);
    final (stepsLabel, stepsValue) = _splitLabelValue(post.steps);
    final (durationLabel, durationValue) = _splitLabelValue(post.duration);

    return GestureDetector(
      child: Card(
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
                      builder: (context) => ProfilePage(),
                    ),
                  );
                },
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 25,
                      backgroundImage: post.avatarUrl != null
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
                            post.name,
                            style: TextStyle(
                              color: Theme.of(context).primaryColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          Row(
                            children: [
                              Text(
                                "${post.group} ",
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
                    IconButton(
                      icon: Icon(
                        Icons.delete,
                        color: Theme.of(context).primaryColor,
                        size: 25,
                      ),
                      onPressed: () {
                        _showDeleteBottomSheet(post, postIndex);
                      },
                    )
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(18.0, 0.0, 18.0, 0.0),
              child: Text(
                post.message,
                style: TextStyle(
                  color: Theme.of(context).primaryColor,
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            // SizedBox(height: 10),
            Padding(
              padding: EdgeInsets.fromLTRB(5.0, 0.0, 25.0, 0.0),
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
                          // Column(
                          //   crossAxisAlignment: CrossAxisAlignment.start,
                          //   children: [
                          //     Text(
                          //       stepsLabel,
                          //       style: TextStyle(
                          //         color: Color(0xFFFFD700),
                          //         fontWeight: FontWeight.w600,
                          //         fontSize: 13,
                          //       ),
                          //     ),
                          //     Text(
                          //       stepsValue,
                          //       style: TextStyle(
                          //         color: Theme.of(context).primaryColor,
                          //         fontSize: 20,
                          //         fontWeight: FontWeight.w700,
                          //       ),
                          //     ),
                          //   ],
                          // ),
                          // SizedBox(width: 30),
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
            Obx(() => postImages[postIndex].isNotEmpty
                ? GestureDetector(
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
                padding: EdgeInsets.symmetric(vertical: 0.0),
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
                          controller: pageControllers[postIndex],
                          itemCount: postImages[postIndex].length,
                          onPageChanged: (i) {
                            pageIndexNotifiers[postIndex].value = i;
                          },
                          itemBuilder: (context, pageIndex) {
                            String imageUrl =
                            postImages[postIndex][pageIndex];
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
                                  print(
                                      'Failed to load post image: $error');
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
                        if (postImages[postIndex].length > 1)
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .scaffoldBackgroundColor,
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: ValueListenableBuilder<int>(
                                valueListenable:
                                pageIndexNotifiers[postIndex],
                                builder: (context, value, child) {
                                  return Text(
                                    '${value + 1}/${postImages[postIndex].length}',
                                    style: TextStyle(
                                      color:
                                      Theme.of(context).primaryColor,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        if (postImages[postIndex].length > 1)
                          Positioned(
                            bottom: 8,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: ValueListenableBuilder<int>(
                                valueListenable:
                                pageIndexNotifiers[postIndex],
                                builder: (context, value, child) {
                                  return AnimatedSmoothIndicator(
                                    activeIndex: value,
                                    count: postImages[postIndex].length,
                                    effect: WormEffect(
                                      dotHeight: 8,
                                      dotWidth: 8,
                                      activeDotColor:
                                      Theme.of(context).primaryColor,
                                      dotColor: Theme.of(context)
                                          .primaryColor
                                          .withOpacity(0.3),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            )
                : SizedBox.shrink()),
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
                            isLiked: post.isLiked,
                            //  likeCount: post.kudos,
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
                            // countBuilder: (int? count, bool isLiked, String text) {
                            //   return Text(
                            //     text,
                            //     style: TextStyle(
                            //       color: isLiked ? Colors.green : Colors.grey,
                            //       fontWeight: FontWeight.bold,
                            //     ),
                            //   );
                            // },
                            onTap: (bool isLiked) async {
                              if (_isLiking) return isLiked;
                              setState(() => _isLiking = true);
                              final previousIsLiked = isLiked;
                              final previousKudos = post.kudos;
                              final previousLikedBy =
                              List<String>.from(post.likedByUsersUrl);
                              final currentUserAvatarUrl =
                              "${Services.baseURL}${foodController.image.value}"
                                  .replaceAll("//api", "/api");

                              if (currentUserAvatarUrl.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content:
                                      Text('User avatar URL is empty')),
                                );
                                setState(() => _isLiking = false);
                                return previousIsLiked;
                              }

                              setState(() {
                                post.isLiked = !isLiked;
                                post.kudos += post.isLiked ? 1 : -1;
                                if (post.isLiked) {
                                  if (!post.likedByUsersUrl
                                      .contains(currentUserAvatarUrl)) {
                                    post.likedByUsersUrl
                                        .insert(0, currentUserAvatarUrl);
                                  }
                                } else {
                                  post.likedByUsersUrl
                                      .remove(currentUserAvatarUrl);
                                }
                              });

                              try {
                                await _toggleLike(
                                    post.id, post.isLiked, post.group);
                              } catch (e) {
                                setState(() {
                                  post.isLiked = previousIsLiked;
                                  post.kudos = previousKudos;
                                  post.likedByUsersUrl = previousLikedBy;
                                });
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content:
                                      Text('Failed to toggle like: $e')),
                                );
                              } finally {
                                setState(() => _isLiking = false);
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
                              "  ${post.kudos} likes",
                              style: TextStyle(
                                  color: Theme.of(context).primaryColor,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      // AnimatedBuilder(
                      //   animation: _overlayAnimationController,
                      //   builder: (context, child) {
                      //     return Opacity(
                      //       opacity: _overlayOpacityAnimation.value,
                      //       child: Transform.scale(
                      //         scale: _overlayScaleAnimation.value,
                      //         child: Icon(
                      //           Icons.favorite_border_outlined,
                      //           color: Colors..withOpacity(0.8),
                      //           size: 50,
                      //         ),
                      //       ),
                      //     );
                      //   },
                      // ),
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
                      if (post.comments > 0)
                        InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => CommentPage(post: post),
                              ),
                            );
                          },
                          child: Text(
                            post.comments == 1
                                ? "${post.comments}"
                                : "${post.comments}",
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).primaryColor,
                            ),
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
                  // Navigator.pop(
                  // context); // close bottom sheet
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

                  //Show loader while preparing to share
                  // EasyLoading.show(status: "Please Wait...");
                  // try {
                  // String shareText = "🌟 Mission 2040 🌟\n\n"
                  // "${post.name} completed a ${post.group} activity!\n"
                  // "${post.distance}\n"
                  // "${post.steps}\n"
                  // "${post.duration}"
                  // "${post.type == "Running" || post.type == "Cycling"
                  // ? "${Services.shareUrl}share?id=${post.id}&isRunning=true"
                  // : "${Services.shareUrl}share?id=${post.id}"}";
                  //    Add user input message to the share text
                  // if (userText!.trim().isNotEmpty) {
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
                  // "Mission 2040 - ${post.name}'s ${post.group} Activity",
                  // );
                  // await file.delete();
                  // } else {
                  // EasyLoading.dismiss();
                  // print(
                  // 'Failed to download image: HTTP ${response.statusCode}');
                  // await Share.share(
                  // shareText,
                  // subject:
                  // "Mission 2040 - ${post.name}'s ${post.group} Activity",
                  // );
                  // }
                  // } else {
                  // EasyLoading.dismiss();
                  // await Share.share(
                  // shareText,
                  // subject:
                  // "Mission 2040 - ${post.name}'s ${post.group} Activity",
                  // );
                  // }
                  // } catch (e) {
                  // EasyLoading.dismiss();
                  // print('Error during sharing: $e');
                  // EasyLoading.showError('Failed to share: $e');
                  // } finally {
                  // EasyLoading.dismiss();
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
      ),
    );
  }

  void _showDeleteBottomSheet(Post1 post, int index) {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (BuildContext context) {
        return Padding(
          padding: EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                  child: Text('🗑️ Are you sure?',
                      style: GoogleFonts.poppins(
                          fontSize: 18, fontWeight: FontWeight.bold))),
              SizedBox(height: 12),
              Center(
                  child: Text(
                      'This post will be deleted permanently.\nYou cannot undo this action.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                          fontSize: 14, color: Colors.grey[700]))),
              SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                      child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text('Cancel'))),
                  SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent),
                      onPressed: () async {
                        final postId = post.id;
                        final childId = post.postUserId;
                        final isRunning = post.group.toLowerCase() == 'running';

                        if (postId.isEmpty || childId.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content:
                              Text("Post ID or Child ID is missing.")));
                          return;
                        }

                        Navigator.pop(context);
                        EasyLoading.show(status: 'Deleting post...');
                        bool success = await Services.deletePosts(
                            postId, childId, isRunning);

                        if (!mounted) return;

                        if (success) {
                          // Find the actual index in the posts list
                          final actualIndex = posts.indexWhere((p) => p.id == postId);
                          if (actualIndex != -1) {
                            setState(() {
                              // Remove from all lists
                              posts.removeAt(actualIndex);
                              postImages.removeAt(actualIndex);

                              // Dispose and remove controllers
                              pageControllers[actualIndex].dispose();
                              pageControllers.removeAt(actualIndex);

                              // Dispose and remove notifiers
                              pageIndexNotifiers[actualIndex].dispose();
                              pageIndexNotifiers.removeAt(actualIndex);

                              // Rebuild the grouped posts
                              _groupPosts();
                            });
                          }
                          EasyLoading.showSuccess("Poof! Your post is gone.");
                        } else {
                          EasyLoading.showError(
                              "Glitch alert! Couldn't delete the post.");
                        }
                      },
                      child: Text('Continue'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildShimmerLoading() {
    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: 3,
      itemBuilder: (context, index) {
        return Shimmer.fromColors(
          baseColor: Colors.grey[300]!,
          highlightColor: Colors.grey[100]!,
          child: Card(
            margin: const EdgeInsets.symmetric(vertical: 8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.all(18.0),
                  child: Row(
                    children: [
                      CircleAvatar(radius: 30, backgroundColor: Colors.white),
                      SizedBox(width: 15),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 100,
                            height: 20,
                            color: Colors.white,
                          ),
                          SizedBox(height: 5),
                          Container(
                            width: 150,
                            height: 15,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(25.0, 12.0, 25.0, 0.0),
                  child: Container(
                    width: double.infinity,
                    height: 20,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 10),
                Padding(
                  padding: EdgeInsets.all(18.0),
                  child: Row(
                    children: [
                      Container(width: 80, height: 20, color: Colors.white),
                      SizedBox(width: 30),
                      Container(width: 80, height: 20, color: Colors.white),
                    ],
                  ),
                ),
                SizedBox(height: 35),
                Container(
                  height: 320,
                  width: double.infinity,
                  color: Colors.white,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _scrollController.dispose();
    for (var controller in pageControllers) {
      controller.dispose();
    }
    for (var notifier in pageIndexNotifiers) {
      notifier.dispose();
    }
    _overlayAnimationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        EasyLoading.dismiss();
        final postBox = Hive.box<Post1>('postsBox');
        await postBox.clear(); // clear the box
        Navigator.pop(context); // navigate back
        return false; // prevent default pop
      },
      child: SafeArea(
        bottom: true,
        top: true,
        child: Scaffold(
          backgroundColor: Theme.of(context).cardColor,
          appBar: AppBar(
            backgroundColor: Theme.of(context).cardColor,
            elevation: 0,
            title: Text('Posts',
                style: GoogleFonts.poppins(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).primaryColor)),
            leading: IconButton(
              onPressed: () async {
                EasyLoading.dismiss();
                final postBox = Hive.box<Post1>('postsBox');
                await postBox.clear(); // clear the box
                Navigator.pop(context); // navigate back
              },
              icon: Icon(Icons.arrow_back_ios,
                  size: 20, color: Theme.of(context).primaryColor),
            ),
          ),
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: _onRefresh,
              child: Stack(
                children: [
                  if (isInitialLoading)
                    Center(child: Text(""))
                  else
                    Obx(() {
                      if (posts.isEmpty) {
                        return Center(child: Text("No posts found"));
                      }
                      return ListView.builder(
                        controller: _scrollController,
                        physics: AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.symmetric(horizontal: 0.0, vertical: 5),
                        itemCount: groupedPosts.keys.length + (hasMoreData ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index >= groupedPosts.keys.length) {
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
                                  child: Text(group,
                                      style: GoogleFonts.poppins(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.yellow.shade100)),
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
        ),
      ),
    );
  }
}
