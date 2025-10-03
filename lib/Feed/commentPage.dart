import 'dart:convert';
import 'package:dietplanner/Feed/LikesByPage.dart';
import 'package:dietplanner/GetX/GetXController.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:get/get.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import '../Profile/ProfilePage.dart';
import '../services/services.dart';
import '../viewersProfile/viewersProfilePage.dart';
import 'PostModel.dart';

class CommentPage extends StatefulWidget {
  final Post1 post;

  const CommentPage({
    super.key,
    required this.post,
  });

  @override
  State<CommentPage> createState() => _CommentPageState();
}

class _CommentPageState extends State<CommentPage> {
  List<Map<String, dynamic>> comments = [];
  bool isLoading = true;
  String? errorMessage;
  final TextEditingController _commentController = TextEditingController();
  bool _isSending = false;
  final FoodController foodController = Get.find<FoodController>();
  final GlobalKey mapKey = GlobalKey(); //

  @override
  void initState() {
    super.initState();
    print('CommentPage: Initializing with postId: ${widget.post.id}');
    _fetchComments();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _fetchComments() async {
    try {
      final fetchedComments = await Services.getComments(widget.post.id);
      print(
          'CommentPage: Fetched ${fetchedComments.length} comments: $fetchedComments');
      setState(() {
        comments = fetchedComments;
        isLoading = false;
      });
    } catch (e) {
      print('CommentPage: Error fetching comments: $e');
      setState(() {
        errorMessage = 'Failed to load comments: $e';
        isLoading = false;
      });
    }
  }

  Future<void> _postComment() async {
    if (_commentController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a comment')),
      );
      return;
    }
    setState(() => _isSending = true);
    try {
      final success = await Services.postComment(
        postId: widget.post.id,
        comment: _commentController.text.trim(),
        childId: foodController.childId.value,
        activity: widget.post.activity,
      );
      if (success) {
        _commentController.clear();
        await _fetchComments();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to post comment')),
        );
      }
    } catch (e) {
      print('CommentPage: Error posting comment: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      setState(() => _isSending = false);
    }
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();
      final difference = now.difference(date);
      if (difference.inSeconds < 60) return 'Just now';
      if (difference.inMinutes < 60) return '${difference.inMinutes}m';
      if (difference.inHours < 24) return '${difference.inHours}h';
      if (difference.inDays < 7) return '${difference.inDays}d';
      final weeks = (difference.inDays / 7).floor();
      return '${weeks}w';
    } catch (e) {
      print('Error parsing date: $dateStr, error: $e');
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
                placeholder: (context, url) =>
                    const CircularProgressIndicator(strokeWidth: 1),
                errorWidget: (context, url, error) {
                  print(
                      'CommentPage: Failed to load avatar image: $url, error: $error');
                  return _buildDefaultAvatar();
                },
              )
            : _buildDefaultAvatar(),
      ),
    );
  }

  Widget _buildDefaultAvatar() {
    return Image.asset(
      'assets/profile.jpeg',
      fit: BoxFit.cover,
      width: 40,
      height: 40,
      errorBuilder: (context, error, stackTrace) {
        print('CommentPage: Failed to load asset image: $error');
        return const Icon(Icons.person, size: 20, color: Colors.grey);
      },
    );
  }

  (String, String) _splitLabelValue(String text) {
    final parts = text.split(' : ');
    if (parts.length == 2) {
      return (parts[0].trim(), parts[1].trim());
    }
    return ('', text.trim());
  }

  List<List<double>> _convertRouteToPoints(List<dynamic> mappingPoint) {
    return mappingPoint
        .map<List<double>>((point) => [point['lon'] * 1.0, point['lat'] * 1.0])
        .toList();
  }

  Widget _buildPostCard() {
    final post = widget.post;
    final (distanceLabel, distanceValue) = _splitLabelValue(post.distance);
    final (stepsLabel, stepsValue) = _splitLabelValue(post.steps);
    final (durationLabel, durationValue) = _splitLabelValue(post.duration);

    return Card(
      color: Theme.of(context).scaffoldBackgroundColor,
      margin: EdgeInsets.only(bottom: 0),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (post.type != "Running" &&
              post.postImage != null &&
              post.postImage!.isNotEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 20.0),
              child: Container(
                height: 320,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(0.0),
                  child: Image(
                    image: NetworkImage(
                      post.postImage!.replaceFirst('//api', '/api'),
                    ),
                    fit: BoxFit.fitWidth,
                    errorBuilder: (context, error, stackTrace) {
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
                ),
              ),
            )
          // Map for running posts
          else if (post.type == "Running" &&
              post.mappingPoint != null &&
              post.mappingPoint!.isNotEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 5.0),
              child: Container(
                height: MediaQuery.of(context).size.height * 0.6,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 0, vertical: 0),
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: RepaintBoundary(
                    key: mapKey,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: MapWidget(
                        key: ValueKey('map_${post.id}'),
                        cameraOptions: CameraOptions(
                          center: Point(
                            coordinates: Position(
                              (post.mappingPoint![0]['lon'] ?? 0.0) as double,
                              (post.mappingPoint![0]['lat'] ?? 0.0) as double,
                            ),
                          ),
                          zoom: 14.0,
                        ),
                        styleUri: "mapbox://styles/mapbox/dark-v11",
                        onMapCreated: (MapboxMap mapboxMap) async {
                          // Disable user interactions
                          await mapboxMap.gestures
                              .updateSettings(GesturesSettings(
                            scrollEnabled: true,
                            quickZoomEnabled: true,
                            rotateEnabled: true,
                            pitchEnabled: true,
                          ));
                          final List<List<double>> lineCoords =
                              _convertRouteToPoints(post.mappingPoint!);
                          final geoJson = jsonEncode({
                            "type": "Feature",
                            "geometry": {
                              "type": "LineString",
                              "coordinates": lineCoords,
                            },
                          });

                          await mapboxMap.style.addSource(GeoJsonSource(
                            id: 'route_source_${post.id}',
                            data: geoJson,
                          ));

                          await mapboxMap.style.addLayer(LineLayer(
                            id: 'route_layer_${post.id}',
                            sourceId: 'route_source_${post.id}',
                            lineColor: Colors.red.value, // Red line
                            lineWidth: 4,
                          ));
                        },
                      ),
                    ),
                  ),
                ),
              ),
            )
          // Fallback for no image or map
          else
            Padding(
              padding: EdgeInsets.fromLTRB(25.0, 0.0, 25.0, 10.0),
              child: Text(
                " ",
                style: TextStyle(
                  color: Theme.of(context).primaryColor,
                  fontSize: 15,
                ),
              ),
            ),
          //
          SizedBox(height: 0),
          Padding(
            padding: EdgeInsets.fromLTRB(25.0, 0.0, 25.0, 0.0),
            child: Text(
              post.message,
              style: TextStyle(
                color: Theme.of(context).primaryColor,
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          InkWell(
            onTap: () => post.postUserId == foodController.childId.value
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
                  ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(25.0, 0.0, 25.0, 0.0),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 15,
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
                        Row(
                          children: [
                            Text(
                              post.name,
                              style: TextStyle(
                                color: Theme.of(context).primaryColor,
                                fontWeight: FontWeight.normal,
                                fontSize: 15,
                              ),
                            ),
                            SizedBox(width: 15),
                            Text(
                              "(${post.group})",
                              style: TextStyle(
                                color: Theme.of(context)
                                    .primaryColor
                                    .withOpacity(0.7),
                                fontWeight: FontWeight.normal,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Text(
                              post.dateTime ?? 'Unknown time',
                              style: TextStyle(
                                color: Theme.of(context)
                                    .primaryColor
                                    .withOpacity(0.7),
                                fontWeight: FontWeight.normal,
                                fontSize: 14,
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
            padding: EdgeInsets.fromLTRB(10.0, 0.0, 25.0, 0.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(18.0, 0.0, 18.0, 18.0),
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
                              stepsLabel,
                              style: TextStyle(
                                color: Color(0xFFFFD700),
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              stepsValue,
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

          Padding(
            padding: EdgeInsets.fromLTRB(25.0, 0.0, 25.0, 5.0),
            child: Row(
              children: [
                if (post.likedByUsersUrl.any((url) => url.isNotEmpty))
                  SizedBox(
                    width: post.likedByUsersUrl.length * 25 + 10,
                    height: 30,
                    child: Stack(
                      children:
                          List.generate(post.likedByUsersUrl.length, (index) {
                        final imageUrl = post.likedByUsersUrl[index];
                        return Positioned(
                          left: index * 20.0,
                          child: ClipOval(
                            child: Container(
                              width: 25,
                              height: 25,
                              color: Colors.grey[200],
                              child: imageUrl.isNotEmpty
                                  ? CachedNetworkImage(
                                      imageUrl: imageUrl,
                                      fit: BoxFit.cover,
                                      placeholder: (context, url) => Center(
                                          child: CircularProgressIndicator(
                                              strokeWidth: 1)),
                                      errorWidget: (context, url, error) {
                                        print(
                                            'Failed to load: $url, error: $error');
                                        return Image.asset(
                                          'assets/profile.jpeg',
                                          fit: BoxFit.cover,
                                        );
                                      },
                                    )
                                  : Image.asset(
                                      'assets/profile.jpeg',
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                        print(
                                            'Failed to load avatar fallback: $error');
                                        return Icon(Icons.person,
                                            size: 16, color: Colors.grey);
                                      },
                                    ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                if (post.likedByUsersUrl.any((url) => url.isNotEmpty))
                  SizedBox(width: 6),
                InkWell(
                     onTap:  (){ Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => LikesByPage(post: post),
                    ),
                  );},
                  child: Text(
                    "${post.kudos} likes",
                    style: TextStyle(color: Theme.of(context).primaryColor,fontWeight: FontWeight.bold),
                  ),
                ),

              ],
            ),
          ),
        ],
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
              onPressed: _isSending ? null : _postComment,
              icon: Icon(
                Icons.send,
                size: 35,
                color: _isSending ? Colors.grey : Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommentItem(Map<String, dynamic> comment) {
    print('CommentPage: Building comment item: $comment');
    final child = comment['childId'] ?? {};
    final imageUrl = Services.getFullImageUrl(child['image']?.toString());
    final name = child['name']?.toString() ?? 'Anonymous';
    final childId =child['_id'] ?? 0;
    final commentText = comment['comment']?.toString() ?? '';
    final createdAt = comment['createdAt']?.toString() ?? '';

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.0, horizontal: 10.0),
      child: ListTile(
        leading: GestureDetector(
            onTap: () =>childId == foodController.childId.value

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
                  userId: childId ?? 0,
                  profileDetails: {},
                ),
              ),
            ),
            child: _buildAvatar(imageUrl)),
        title: Row(
          children: [
            Text(
              name,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(
              width: 10,
            ),
            Icon(
              Icons.circle,
              size: 5,
            ),
            SizedBox(
              width: 10,
            ),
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
                  fontSize: 14, color: Theme.of(context).primaryColor),
            ),
            // SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return  Padding(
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

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            errorMessage!,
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

  Widget _buildEmptyState() {
    return  Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            "",
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.red, fontSize: 16),
          ),
          Text(
            'No comments yet',
            style: TextStyle(fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentList() {
    print(
        'CommentPage: Building comment list with ${comments.length} comments');
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          children: [
            if (comments.isEmpty) _buildEmptyState(),
            if (comments.isNotEmpty)
              ...comments
                  .asMap()
                  .entries
                  .map((entry) => _buildCommentItem(entry.value))
                  .toList(),
            // SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    print(
        'CommentPage: Building UI, isLoading: $isLoading, errorMessage: $errorMessage, comments: ${comments.length}');
    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          leading: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: IconButton(
              onPressed: () => Navigator.pop(context),icon: Icon(Icons.arrow_back,     color: Theme.of(context).primaryColor, size: 23,),),
          ),
          title: Text('Comments',
              style: TextStyle(color: Theme.of(context).primaryColor)),
          backgroundColor: Theme.of(context).cardColor,
          foregroundColor: Colors.white,
        ),
        body: SafeArea(
          child: Column(
            children: [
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
      ),
    );
  }
}
