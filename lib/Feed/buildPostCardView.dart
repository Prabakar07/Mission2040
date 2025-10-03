import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:like_button/like_button.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import '../Chat/shareToChatPage.dart';
import '../GetX/GetXController.dart';
import '../Profile/ProfilePage.dart';
import '../Services/Services.dart';
import '../viewersProfile/viewersProfilePage.dart';
import 'LikesByPage.dart';
import 'MapPostViewPage.dart';
import 'PostModel.dart';


Widget buildPostCard({
  required BuildContext context,
  required Post1 post,
  required int postIndex,
  required List<List<String>> postImages,
  required List<int> currentIndices,
  required List<PageController> pageControllers,
  required AnimationController overlayAnimationController,
  required Function(String, bool, String) toggleLike,
  required VoidCallback showCommentsBottomSheet,
  required Function(int, int) onPageChanged,
  required Function(Post1) updatePost,
  bool showUnfollow = true,
}) {
  final FoodController foodController = Get.find<FoodController>();
  final (distanceLabel, distanceValue) = _splitLabelValue(post.distance);
  final (stepsLabel, stepsValue) = _splitLabelValue(post.steps);
  final (durationLabel, durationValue) = _splitLabelValue(post.duration);

  // Check if postImages[postIndex] is valid
  final hasImages = postImages.isNotEmpty &&
      postIndex >= 0 &&
      postIndex < postImages.length &&
      postImages[postIndex].isNotEmpty;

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
          padding: const EdgeInsets.all(18.0),
          child: Row(
            children: [
              GestureDetector(
                onTap: post.postUserId == foodController.childId.value
                    ? () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ProfilePage(),
                  ),
                )
                    : () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ViewersProfilePage(
                      userId: post.postUserId,
                      profileDetails: {},
                    ),
                  ),
                ),
                child: CircleAvatar(
                  radius: 30,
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
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.name,
                      style: TextStyle(
                        color: Theme.of(context).primaryColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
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
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          post.dateTime,
                          style: TextStyle(
                            color: Theme.of(context)
                                .primaryColor
                                .withOpacity(0.7),
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (showUnfollow &&
                  post.postUserId != foodController.childId.value)
                post.isFollowing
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
                                      leading: const Icon(
                                          Icons.person_remove,
                                          color: Colors.red),
                                      title: const Text(
                                        'Unfollow',
                                        style: TextStyle(
                                            fontSize: 20,
                                            color: Colors.red),
                                      ),
                                      onTap: () async {
                                        try {
                                          final response = await Services
                                              .updateFollowingStatus({
                                            "id": foodController
                                                .childId.value,
                                            "childId": post.postUserId,
                                            "status": "Unfollowing",
                                          });
                                          if (response["success"] == true) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                    'Successfully unfollowed ${post.name}'),
                                                backgroundColor:
                                                    Colors.green,
                                              ),
                                            );
                                            Navigator.pop(context);
                                          }
                                        } catch (e) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                                content: Text(
                                                    'Failed to unfollow: $e')),
                                          );
                                        }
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
                      ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(25.0, 12.0, 25.0, 0.0),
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
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.fromLTRB(10.0, 0.0, 25.0, 0.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(18.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            distanceLabel,
                            style: const TextStyle(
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
                      const SizedBox(width: 30),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            durationLabel,
                            style: const TextStyle(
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
        const SizedBox(height: 35),
        if (hasImages)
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
              padding: const EdgeInsets.symmetric(vertical: 10.0),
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
                          onPageChanged(postIndex, i);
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
                              placeholder: (context, url) => const Center(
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
                              color: Theme.of(context).scaffoldBackgroundColor,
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
                                activeDotColor: Theme.of(context).primaryColor,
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
        // const SizedBox(height: 0),
        // Padding(
        //   padding: const EdgeInsets.fromLTRB(25.0, 0.0, 25.0, 15.0),
        //   child: Row(
        //     children: [
        //       if (post.likedByUsersUrl.any((url) => url.isNotEmpty))
        //         const SizedBox(width: 6),
        //       Text(
        //         "${post.kudos} gave kudos",
        //         style: TextStyle(color: Theme.of(context).primaryColor),
        //       ),
        //       const Spacer(),
        //       if (post.comments > 0)
        //         Text(
        //           post.comments == 1
        //               ? "${post.comments} comment"
        //               : "${post.comments} comments",
        //           style: TextStyle(
        //             color: Theme.of(context).primaryColor,
        //           ),
        //         ),
        //     ],
        //   ),
        // ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.fromLTRB(0.0, 0.0, 0.0, 15.0),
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
                        // likeCount: post.kudos,
                        animationDuration: const Duration(milliseconds: 2500),
                        circleColor: CircleColor(
                          start: Colors.redAccent.shade100,
                          end: Colors.redAccent.shade400,
                        ),
                        bubblesColor: const BubblesColor(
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
                          final previousIsLiked = post.isLiked;
                          final previousKudos = post.kudos;
                          final previousLikedBy =
                              List<String>.from(post.likedByUsersUrl);
                          final currentUserAvatarUrl =
                              "${Services.baseURL}${foodController.image.value}"
                                  .replaceAll("//api", "/api");

                          if (currentUserAvatarUrl.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('User avatar URL is empty')),
                            );
                            return previousIsLiked;
                          }

                          // Trigger animation
                          overlayAnimationController.forward(from: 0.0);

                          // Optimistic UI update
                          final updatedPost = post.copyWith(
                            isLiked: !isLiked,
                            kudos: post.kudos + (!isLiked ? 1 : -1),
                            likedByUsersUrl:
                                List<String>.from(post.likedByUsersUrl),
                          );
                          if (!isLiked) {
                            if (!updatedPost.likedByUsersUrl
                                .contains(currentUserAvatarUrl)) {
                              updatedPost.likedByUsersUrl
                                  .insert(0, currentUserAvatarUrl);
                            }
                          } else {
                            updatedPost.likedByUsersUrl
                                .remove(currentUserAvatarUrl);
                          }
                          updatePost(updatedPost);

                          try {
                            await toggleLike(post.id, !isLiked, post.group);
                          } catch (e) {
                            updatePost(post.copyWith(
                              isLiked: previousIsLiked,
                              kudos: previousKudos,
                              likedByUsersUrl: previousLikedBy,
                            ));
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
              IconButton(
                onPressed: showCommentsBottomSheet,
                icon: Icon(
                  Icons.comment_outlined,
                  color: Theme.of(context).primaryColor,
                  size: 25,
                ),
              ),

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
                      String userText = "";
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

(String, String) _splitLabelValue(String text) {
  final parts = text.split(' : ');
  if (parts.length == 2) {
    return (parts[0].trim(), parts[1].trim());
  }
  return ('', text.trim());
}
