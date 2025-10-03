import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dietplanner/Chat/shareToChatPage.dart';
import 'package:dietplanner/Chat/viewChatList.dart';
import 'package:dietplanner/Feed/LikesByPage.dart';
import 'package:dietplanner/Feed/MapPostViewPage.dart';
import 'package:dietplanner/Feed/WhoToFollow.dart';
import 'package:dietplanner/GetX/GetXController.dart';
import 'package:dietplanner/Profile/ProfilePage.dart';
import 'package:double_back_to_close_app/double_back_to_close_app.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;
import 'package:like_button/like_button.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import '../Feed/CarousalFeed.dart';
import '../Feed/PeopleSuggessionPage.dart';
import '../Feed/commentPage.dart';
import '../Services/Services.dart';
import '../viewersProfile/viewersProfilePage.dart';
import '../Feed/PostModel.dart';

class FeedsPage extends StatefulWidget {
  static void refresh(BuildContext context) {
    final state = context.findAncestorStateOfType<FeedsPageState>();
    state?._onRefresh();
  }

  static List<Post1>? _cachedPosts;
  static List<List<String>>? _cachedPostImages;
  static List<Map<String, dynamic>>? _cachedStatsData;

  FeedsPage({
    Key? key,
  }) : super(key: key);

  static void clearCache() {
    _cachedPosts = null;
    _cachedPostImages = null;
    _cachedStatsData = null;
  }

  @override
  FeedsPageState createState() => FeedsPageState();
}

class FeedsPageState extends State<FeedsPage>
    with AutomaticKeepAliveClientMixin, TickerProviderStateMixin {
  final GlobalKey<RefreshIndicatorState> _refreshIndicatorKey =
      GlobalKey<RefreshIndicatorState>();
  // Pagination variables
  bool hasMoreData = true;
  bool isFetchingMore = false;
  int pageNumber = 1;
  final int pageSize = 10;
  final ScrollController _scrollController = ScrollController();
  String userText = "";

  // Existing variables
  List<Post1> posts = [];
  List<List<String>> postImages = [];
  List<int> currentIndices = [];
  List<PageController> pageControllers = [];
  List<Map<String, dynamic>> statsData = [];
  List<String> likedByUsersUrl = [];
  List<Map<String, dynamic>> challenges = [
    {"ChallengeType": "Running"},
    {"ChallengeType": "Pushups"},
    {"ChallengeType": "Pullups"},
    {"ChallengeType": "Squats"},
    {"ChallengeType": "Plank"},
    {"ChallengeType": "Skipping"},
    {"ChallengeType": "Cycling"},
  ];
  bool isLoading = false;
  bool isRefreshing = false;
  String? errorMessage;
  bool _isLiking = false;
  Timer? _debounceTimer;
  final FoodController foodController = Get.find<FoodController>();
  int? _challengesCarouselIndex;
  int? _whoToFollowIndex;
  bool _hasLoadedOnce = false;

  late AnimationController _overlayAnimationController;
  late Animation<double> _overlayScaleAnimation;
  late Animation<double> _overlayOpacityAnimation;

  @override
  bool get wantKeepAlive => true;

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

    // Initialize scroll controller listener with debounce
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 300 &&
          hasMoreData &&
          !isFetchingMore &&
          !isLoading) {
        print('Triggering fetchData at page $pageNumber');

        // Show loader instantly
        setState(() {
          isLoading = true;
        });

        _debounceTimer?.cancel();
        _debounceTimer = Timer(const Duration(milliseconds: 200), () {
          _fetchData();
        });
      }
    });
    ;

    // Load cached data if available
    if (FeedsPage._cachedPosts != null &&
        FeedsPage._cachedPostImages != null &&
        FeedsPage._cachedStatsData != null) {
      setState(() {
        posts = FeedsPage._cachedPosts!;
        postImages = FeedsPage._cachedPostImages!;
        statsData = FeedsPage._cachedStatsData!;
        currentIndices = List.generate(posts.length, (_) => 0);
        pageControllers = List.generate(posts.length, (_) => PageController());
        isLoading = false;
        isRefreshing = false;
        errorMessage = null;
        pageNumber = (posts.length / pageSize).ceil() + 1;
        isFetchingMore = false;
        hasMoreData = true;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.position.maxScrollExtent <=
            _scrollController.position.viewportDimension) {
          _fetchData();
        }
      });
    } else {
      _fetchData();
    }
  }

  Future<Map<String, dynamic>> _fetchPosts() async {
    try {
      final stopwatch = Stopwatch()..start();
      final response = await http
          .post(
        Uri.parse('${Services.baseURL}/challenge/getAllFollowingPost'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'childId': foodController.childId.value,
          'skip': pageNumber,
          'limit': pageSize
        }),
      )
          .timeout(Duration(seconds: 10), onTimeout: () {
        throw Exception('Request timed out after 10 seconds');
      });

      stopwatch.stop();
      print('Fetch posts took ${stopwatch.elapsedMilliseconds}ms');

      if (response.statusCode == 200) {
        final postData = jsonDecode(response.body);
        if (postData['success'] == true) {
          final List<dynamic> postList = postData['data'] ?? [];
          if (postList.isEmpty) {
            return {'success': true, 'data': [], 'hasMore': false};
          }

          final newPosts = postList
              .map((json) {
                if (json['_id'] == null || json['childInfo'] == null) {
                  print('Invalid post data: $json');
                  return null;
                }
                return Post1.fromJson(json);
              })
              .where((post) => post != null)
              .cast<Post1>()
              .toList();

          return {
            'success': true,
            'data': {
              'posts': newPosts,
              'postImages': newPosts
                  .map((post) => post.postImage != null
                      ? <String>[post.postImage!]
                      : <String>[])
                  .toList(),
            },
            'hasMore': postList.length >= pageSize
          };
        } else {
          throw Exception(
              'Server response unsuccessful: ${postData['message'] ?? 'Unknown error'}');
        }
      } else {
        throw Exception(
            'HTTP ${response.statusCode}: ${response.reasonPhrase}');
      }
    } catch (e, stackTrace) {
      print('Exception in _fetchPosts: $e\n$stackTrace');
      return {'success': false, 'error': e.toString(), 'hasMore': true};
    }
  }

  void _generateRandomIndices(int maxIndex) {
    final random = Random();
    _challengesCarouselIndex = random.nextInt(maxIndex);
    do {
      _whoToFollowIndex = random.nextInt(maxIndex);
    } while (_whoToFollowIndex == _challengesCarouselIndex);
    if (_challengesCarouselIndex! > _whoToFollowIndex!) {
      final temp = _challengesCarouselIndex;
      _challengesCarouselIndex = _whoToFollowIndex;
      _whoToFollowIndex = temp;
    }
    print(
        'Random indices: ChallengesCarousel at $_challengesCarouselIndex, WhoToFollow at $_whoToFollowIndex');
  }

  Future<void> _fetchData({bool isRefresh = false}) async {
    if (isFetchingMore) return;

    setState(() {
      if (!isRefresh && pageNumber == 1) {
        isLoading = true;
      } else {
        isFetchingMore = true;
      }
      if (isRefresh) {
        isRefreshing = true;
      }
    });

    try {
      final stats = await _fetchChallenges();
      final postsResult = await _fetchPosts();

      if (postsResult['success'] == true) {
        final newPosts = postsResult['data']['posts'] as List<Post1>;
        final newPostImages =
            postsResult['data']['postImages'] as List<List<String>>;

        setState(() {
          statsData = stats;
          FeedsPage._cachedStatsData = stats;
          errorMessage = null;

          if (pageNumber == 1 || isRefresh) {
            posts = newPosts;
            postImages = newPostImages;
            currentIndices = List.generate(posts.length, (_) => 0);
            pageControllers.forEach((controller) => controller.dispose());
            pageControllers =
                List.generate(posts.length, (_) => PageController());
          } else {
            posts.addAll(newPosts);
            postImages.addAll(newPostImages);
            currentIndices.addAll(List.generate(newPosts.length, (_) => 0));
            pageControllers.addAll(
                List.generate(newPosts.length, (_) => PageController()));
          }

          FeedsPage._cachedPosts = posts;
          FeedsPage._cachedPostImages = postImages;

          if (isRefresh || pageNumber == 1) {
            _generateRandomIndices(posts.length + 2);
          }

          hasMoreData = postsResult['hasMore'] as bool;
          if (hasMoreData && !isRefresh) {
            pageNumber++;
          }
        });

        // Update Hive cache
        final box = await Hive.openBox<Post1>('posts');
        if (pageNumber == 1 || isRefresh) {
          await box.clear();
        }
        for (var post in newPosts) {
          await box.put(post.id, post);
        }
        print(
            'Cached posts: ${FeedsPage._cachedPosts?.length}, Hive posts: ${box.values.length}');
      } else {
        setState(() {
          errorMessage = postsResult['error'] ?? 'Failed to load posts';
          if (pageNumber == 1) {
            posts = [];
            postImages = [];
          }
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = "Failed to load data: $e";
        if (pageNumber == 1) {
          posts = [];
          postImages = [];
        }
      });
    } finally {
      setState(() {
        isLoading = false;
        isRefreshing = false;
        isFetchingMore = false;
      });
    }
  }

  Future<void> refreshData() async {
    await _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
    _refreshIndicatorKey.currentState?.show();
    await Future.delayed(const Duration(milliseconds: 200));
    await _onRefresh();
  }

  Future<void> _onRefresh() async {
    setState(() {
      pageNumber = 1;
      hasMoreData = true;
      isRefreshing = true;
      FeedsPage.clearCache();
    });

    try {
      await _fetchData(isRefresh: true);
    } catch (e) {
      setState(() {
        errorMessage = "Refresh failed: $e";
      });
    } finally {
      setState(() {
        isRefreshing = false;
      });
    }
  }

  void _unfollow(Post1 post) async {
    try {
      final response = await Services.updateFollowingStatus({
        "id": foodController.childId.value,
        "childId": post.postUserId,
        "status": "Unfollowing",
      });

      if (response["success"] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Successfully unfollowed ${post.name}'),
            backgroundColor: Colors.green,
          ),
        );

        setState(() {
          final newPosts = <Post1>[];
          final newPostImages = <List<String>>[];
          final newPageControllers = <PageController>[];

          for (var i = 0; i < posts.length; i++) {
            if (posts[i].postUserId != post.postUserId) {
              newPosts.add(posts[i]);
              newPostImages.add(postImages[i]);
              newPageControllers.add(pageControllers[i]);
            } else {
              pageControllers[i].dispose();
            }
          }

          posts = newPosts;
          postImages = newPostImages;
          currentIndices = List.generate(posts.length, (_) => 0);
          pageControllers = newPageControllers;
          FeedsPage._cachedPosts = posts;
          FeedsPage._cachedPostImages = postImages;
          _generateRandomIndices(posts.length + 2);
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to unfollow: $e')),
      );
    }
  }

  Future<List<Map<String, dynamic>>> _fetchChallenges() async {
    final challengeData = await Services.fetchWeeklyChallenges(
      childId: foodController.childId.value,
      challengeType: '',
      status: '',
    );

    if (challengeData['success'] == true) {
      return List<Map<String, dynamic>>.from(challengeData['data'] ?? []);
    } else {
      return [];
    }
  }

  Future<void> _toggleLike(
      String postId, bool isLiked, String challengeType) async {
    try {
      final response = await Services.likePost(
        id: postId,
        childId: foodController.childId.value,
        isRunning: challengeType == 'Running' || challengeType == 'Cycling',
      );

      if (response['success'] != true) {
        throw Exception('Failed to toggle like: ${response['message']}');
      }

      if (response['data'] != null && response['data']['likes'] is int) {
        final newLikeCount = response['data']['likes'];
        final box = await Hive.openBox<Post1>('posts');
        final post = box.get(postId);

        if (post != null) {
          final updatedPost = post.copyWith(
            kudos: newLikeCount,
            isLiked: isLiked,
          );
          await box.put(postId, updatedPost);
        }

        setState(() {
          final index = posts.indexWhere((post) => post.id == postId);
          if (index != -1) {
            posts[index] = posts[index].copyWith(
              kudos: newLikeCount,
              isLiked: isLiked,
            );
          }
        });
      }
    } catch (e) {
      print('Error toggling like: $e');
    }
  }

  (String, String) _splitLabelValue(String text) {
    final parts = text.split(' : ');
    if (parts.length == 2) {
      return (parts[0].trim(), parts[1].trim());
    }
    return ('', text.trim());
  }

  Widget _buildPostCard(Post1 post, int postIndex) {
    if (postIndex < 0 ||
        postIndex >= posts.length ||
        postIndex >= postImages.length) {
      return SizedBox.shrink();
    }
    final (distanceLabel, distanceValue) = _splitLabelValue(post.distance);
    final (stepsLabel, stepsValue) = _splitLabelValue(post.steps);
    final (durationLabel, durationValue) = _splitLabelValue(post.duration);
    final GlobalKey mapKey = GlobalKey();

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
            padding: EdgeInsets.fromLTRB(18.0, 18.0, 18.0, 0.0),
            child: GestureDetector(
              onTap: () {
                post.postUserId == foodController.childId.value
                    ? Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ProfilePage(),
                        ),
                      )
                    : Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ViewersProfilePage(
                            userId: post.postUserId,
                            profileDetails: {},
                          ),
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
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              post.dateTime ?? 'Unknown time',
                              style: TextStyle(
                                color: Theme.of(context)
                                    .primaryColor
                                    .withOpacity(0.7),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  post.postUserId == foodController.childId.value
                      ? Padding(
                          padding: EdgeInsets.only(right: 18.0),
                          child: Text("You"),
                        )
                      : post.isFollowing
                          ? IconButton(
                              icon: Icon(
                                Icons.more_horiz_outlined,
                                color: Theme.of(context).primaryColor,
                                size: 30,
                              ),
                              onPressed: () {
                                showModalBottomSheet(
                                  context: context,
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: BorderRadius.zero,
                                  ),
                                  backgroundColor: Theme.of(context).cardColor,
                                  builder: (BuildContext context) {
                                    return Padding(
                                      padding: const EdgeInsets.all(25.0),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          ListTile(
                                            leading: Icon(Icons.person_remove,
                                                color: Colors.red),
                                            title: Text(
                                              'Unfollow',
                                              style: TextStyle(
                                                  fontSize: 20,
                                                  color: Colors.red),
                                            ),
                                            onTap: () {
                                              _unfollow(post);
                                              Navigator.pop(context);
                                            },
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                );
                              },
                            )
                          : Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .secondary
                                    .withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Suggested',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      color: Theme.of(context).primaryColor,
                                      fontWeight: FontWeight.w500,
                                    ),
                              ),
                            )
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(18.0, 12.0, 18.0, 0.0),
            child: Text(
              post.message,
              style: TextStyle(
                color: Theme.of(context).primaryColor,
                fontSize: 15,
                fontWeight: FontWeight.w300,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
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
          // SizedBox(height: 5),
          if (postImages[postIndex].isNotEmpty)
            GestureDetector(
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
                padding: EdgeInsets.symmetric(vertical: 0),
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
                            setState(() {
                              currentIndices[postIndex] = i;
                            });
                          },
                          itemBuilder: (context, pageIndex) {
                            String imageUrl = postImages[postIndex][pageIndex];
                            if (imageUrl.contains('//api')) {
                              imageUrl = imageUrl.replaceFirst('//api', '/api');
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
                        if (postImages[postIndex].length > 1)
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
                                '${currentIndices[postIndex] + 1}/${postImages[postIndex].length}',
                                style: TextStyle(
                                  color: Theme.of(context).primaryColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        if (postImages[postIndex].length > 1)
                          Positioned(
                            bottom: 8,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: AnimatedSmoothIndicator(
                                activeIndex: currentIndices[postIndex],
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
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          SizedBox(height: 0),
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
                          onTap: (bool isLiked) async {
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
                                    content: Text('User avatar URL is empty')),
                              );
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
                            "  ${post.kudos} likes",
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
                // borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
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
                // style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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
                // contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                // padding: EdgeInsets.symmetric(vertical: 14),
                // shape: RoundedRectangleBorder(
                // borderRadius: BorderRadius.circular(12),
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
                // "${post.name} completed a ${post.group} activity!\n"
                // "${post.distance}\n"
                // "${post.duration}\n"
                // "${post.type == "Running" || post.type == "Cycling" ? "https://gtgym.in/share?id=${post.id}&isRunning=true" : "https://gtgym.in/share?id=${post.id}"}";

                // if (userText != null && userText!.trim().isNotEmpty) {
                // shareText = "$userText\n\n$shareText";
                // }

                // if (post.postImage != null && post.postImage!.isNotEmpty) {
                // String imageUrl = post.postImage!;
                // if (imageUrl.contains('//api')) {
                // imageUrl = imageUrl.replaceFirst('//api', '/api');
                // }
                // final response = await http.get(Uri.parse(imageUrl));
                // if (response.statusCode == 200) {
                // final tempDir = await getTemporaryDirectory();
                // final file = File('${tempDir.path}/post_image_${post.id}.jpg');
                // await file.writeAsBytes(response.bodyBytes);
                // EasyLoading.dismiss();

                // await Share.shareXFiles(
                // [XFile(file.path)],
                // text: shareText,
                // subject: "Mission 2040 - ${post.name}'s ${post.group} Activity",
                // );
                // await file.delete();
                // } else {
                // EasyLoading.dismiss();
                // await Share.share(
                // shareText,
                // subject: "Mission 2040 - ${post.name}'s ${post.group} Activity",
                // );
                // }
                // } else {
                // EasyLoading.dismiss();
                // await Share.share(
                // shareText,
                // subject: "Mission 2040 - ${post.name}'s ${post.group} Activity",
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
    _scrollController.dispose();
    _debounceTimer?.cancel();
    for (var controller in pageControllers) {
      controller.dispose();
    }
    _overlayAnimationController.dispose();
    super.dispose();
  }

  String _formatDuration(Duration duration) {
    final hours = duration.inHours.toString().padLeft(2, '0');
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return "$hours:$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (isLoading && pageNumber == 1 && posts.isEmpty) {
      return SafeArea(
        bottom: true,
        top: true,
        child: Scaffold(
          backgroundColor: Theme.of(context).cardColor,
          appBar: _buildAppBar(),
          body: Skeletonizer(
            enabled: true,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  Container(
                    height: 150,
                    margin: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  for (int i = 0; i < 5; i++) ...[
                    Container(
                      margin: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 20,
                                backgroundColor: Colors.grey.shade800,
                              ),
                              SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 120,
                                    height: 16,
                                    color: Colors.grey.shade800,
                                  ),
                                  SizedBox(height: 4),
                                  Container(
                                    width: 80,
                                    height: 14,
                                    color: Colors.grey.shade800,
                                  ),
                                ],
                              ),
                              Spacer(),
                              Container(
                                width: 30,
                                height: 30,
                                color: Colors.grey.shade800,
                              ),
                            ],
                          ),
                          SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            height: 14,
                            color: Colors.grey.shade800,
                          ),
                          SizedBox(height: 8),
                          Container(
                            width: 200,
                            height: 14,
                            color: Colors.grey.shade800,
                          ),
                          SizedBox(height: 16),
                          Container(
                            height: 300,
                            width: double.infinity,
                            color: Colors.grey.shade800,
                          ),
                          SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Container(
                                width: 60,
                                height: 24,
                                color: Colors.grey.shade800,
                              ),
                              Container(
                                width: 60,
                                height: 24,
                                color: Colors.grey.shade800,
                              ),
                              Container(
                                width: 60,
                                height: 24,
                                color: Colors.grey.shade800,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (posts.isEmpty && !isRefreshing) {
      return SafeArea(
        bottom: true,
        top: true,
        child: Scaffold(
          backgroundColor: Theme.of(context).cardColor,
          appBar: _buildAppBar(),
          body: RefreshIndicator(
            key: _refreshIndicatorKey,
            onRefresh: _onRefresh,
            color: Colors.green,
            backgroundColor: Theme.of(context).cardColor,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                children: [
                  WeeklySnapshotCarousel(statsData: statsData),
                  Padding(
                    padding: EdgeInsets.all(25.0),
                    child: Center(
                      child: Text(
                        "Your feed is empty. Follow our legends.",
                        style: TextStyle(fontSize: 16, color: Colors.grey),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  WhoToFollowPage(),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (errorMessage != null && !isLoading && !isRefreshing && posts.isEmpty) {
      return SafeArea(
        bottom: true,
        top: true,
        child: Scaffold(
          backgroundColor: Theme.of(context).cardColor,
          appBar: _buildAppBar(),
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(errorMessage!, style: TextStyle(color: Colors.red)),
                SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _onRefresh,
                  child: Text("Retry", style: TextStyle(color: Colors.green)),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        backgroundColor: Theme.of(context).cardColor,
        appBar: _buildAppBar(),
        body: DoubleBackToCloseApp(
          snackBar: SnackBar(
            content: Row(
              children: [
                Icon(Icons.arrow_back_ios_new, color: Colors.red),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Heading out? Tap back again to exit...',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.grey,
            behavior: SnackBarBehavior.floating,
            margin: EdgeInsets.all(16),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: Duration(seconds: 2),
          ),
          child: Stack(
            children: [
              RefreshIndicator(
                onRefresh: _onRefresh,
                color: Colors.green,
                backgroundColor: Theme.of(context).cardColor,
                displacement: 0.5,
                child: CustomScrollView(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: AnimatedContainer(
                        duration: Duration(milliseconds: 300),
                        height: isRefreshing ? 50 : 0,
                        child: isRefreshing
                            ? Center(
                                child: Padding(
                                  padding: EdgeInsets.only(top: 10),
                                  child: CircularProgressIndicator(
                                    color: Colors.green,
                                    strokeWidth: 2,
                                  ),
                                ),
                              )
                            : SizedBox.shrink(),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: WeeklySnapshotCarousel(statsData: statsData),
                    ),
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          int adjustedIndex = index;
                          if (_challengesCarouselIndex != null &&
                              index >= _challengesCarouselIndex!) {
                            adjustedIndex++;
                          }
                          if (_whoToFollowIndex != null &&
                              index >= _whoToFollowIndex!) {
                            adjustedIndex++;
                          }

                          if (_challengesCarouselIndex == index) {
                            return ChallengesCarousel(challengesData: challenges);
                          }
                          if (_whoToFollowIndex == index) {
                            return WhoToFollowPage();
                          }

                          if (adjustedIndex >= 0 &&
                              adjustedIndex < posts.length) {
                            return _buildPostCard(
                                posts[adjustedIndex], adjustedIndex);
                          }

                          return SizedBox.shrink();
                        },
                        childCount: posts.length +
                            (_challengesCarouselIndex != null ? 1 : 0) +
                            (_whoToFollowIndex != null ? 1 : 0),
                      ),
                    ),
                    if (isLoading )
                      SliverToBoxAdapter(
                        child: Padding(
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
                        ),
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

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: Theme.of(context).cardColor,
      elevation: 0,
      automaticallyImplyLeading: false,
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Mission 2040',
            style: TextStyle(
              fontFamily: 'Billabong',
              fontSize: 25,
              color: Theme.of(context).primaryColor,
            ),
          ),
          Row(
            children: [

              IconButton(
                icon: Icon(Icons.person_search_rounded,
                    color: Colors.green, size: 30),
                onPressed: () {
                  Get.to(() => SuggestedFriendsPage());
                },
              ),
              IconButton(
                icon: Icon(FontAwesomeIcons.facebookMessenger,
                    color: Colors.green, size: 25),
                onPressed: () {
                  Get.to(() => ChatListScreen());
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
