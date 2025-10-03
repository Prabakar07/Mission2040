import 'dart:io';
import 'package:dietplanner/Chat/SocketService.dart';
import 'package:dietplanner/Chat/viewChatList.dart';
import 'package:dietplanner/GetX/GetXController.dart';
import 'package:dietplanner/Services/Services.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:socket_io_client/socket_io_client.dart' as socket_io;

class ShareToChatPage extends StatefulWidget {
  final dynamic post;
  final String userText;
  const ShareToChatPage({Key? key, required this.post, required this.userText})
      : super(key: key);

  @override
  _ShareToChatPageState createState() => _ShareToChatPageState();
}

class _ShareToChatPageState extends State<ShareToChatPage> {
  List<Map<String, dynamic>> users = [];
  Set<String> selectedUsers = {};
  int page = 1;
  int limit = 10;
  String search = '';
  bool isLoading = false;
  bool hasMore = true;
  ScrollController _scrollController = ScrollController();
  TextEditingController _searchController = TextEditingController();
  TextEditingController _messageController = TextEditingController();
  final FoodController childController = Get.find();
  socket_io.Socket? socket;
  final SocketService socketService = SocketService();
  String senderId = "";
  late dynamic post;
  String shareText = "";
  String sharePost = "";

  @override
  void initState() {
    super.initState();
    post = widget.post;
    print("post");
    print(post);
    shareText = widget.userText +
        (widget.userText != "" ? "\n" : "") +
        "🌟 Mission 2040 🌟\n\n"
            "${post.name} completed a ${post.group} activity!\n"
            "${post.distance}\n"
            "${post.duration}";
    sharePost = post.postImage ?? "";
    print("sharePost");
    print(sharePost);
    _messageController.text = shareText;
    senderId = childController.childId.value;
    _initSocket();
    _loadUsers();

    _scrollController.addListener(() {
      if (_scrollController.position.pixels ==
              _scrollController.position.maxScrollExtent &&
          !isLoading &&
          hasMore) {
        _loadUsers(loadMore: true);
      }
    });

    _searchController.addListener(() {
      setState(() {
        search = _searchController.text;
      });
      _refreshUsers();
    });
  }

  Future<void> _loadUsers({bool loadMore = false}) async {
    if (isLoading) return;
    setState(() {
      isLoading = true;
    });
    try {
      String userId = childController.childId.value;
      List<Map<String, dynamic>> newUsers =
          await Services.followersFollowingForChat(userId, page, limit, search);
      setState(() {
        if (loadMore) {
          users.addAll(newUsers);
        } else {
          users = newUsers;
        }
        if (newUsers.length < limit) {
          hasMore = false;
        } else {
          page++;
        }
      });
    } catch (e) {
      print('Error loading users: $e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _refreshUsers() async {
    setState(() {
      page = 1;
      hasMore = true;
    });
    await _loadUsers();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      bottom: true,
      top: true,
      child: Scaffold(
        appBar: AppBar(
          title: Text("Share to Chat"),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Column(
          children: [
            // Search section
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: "Search contacts...",
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.cancel),
                          onPressed: () {
                            setState(() {
                              _searchController.clear();
                              search = '';
                            });
                            _refreshUsers();
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: theme.colorScheme.surfaceVariant,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                ),
              ),
            ),

            // Users list section
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refreshUsers,
                child: users.isEmpty && !isLoading
                    ? _buildEmptyState()
                    : ListView.builder(
                        controller: _scrollController,
                        itemCount: users.length + (isLoading ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == users.length) {
                            return _buildLoader();
                          }
                          final user = users[index];
                          bool isSelected = selectedUsers.contains(user['_id']);

                          return InkWell(
                            onTap: () {
                              setState(() {
                                if (isSelected) {
                                  selectedUsers.remove(user['_id']);
                                } else {
                                  selectedUsers.add(user['_id']);
                                }
                              });
                            },
                            child: Container(
                              color: isSelected
                                  ? theme.colorScheme.primary.withOpacity(0.1)
                                  : Colors.transparent,
                              child: ListTile(
                                leading: CircleAvatar(
                                  radius: 24,
                                  backgroundColor:
                                      theme.colorScheme.primaryContainer,
                                  child: Text(
                                    user['name'][0].toUpperCase(),
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      color: theme.colorScheme.onPrimaryContainer,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  user['name'],
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                subtitle: Text(
                                  '@${user['username']}',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurface
                                        .withOpacity(0.6),
                                  ),
                                ),
                                trailing: isSelected
                                    ? Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: BoxDecoration(
                                          color: theme.colorScheme.primary,
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: const Icon(
                                          Icons.check,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ),

            // Bottom input and image section
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  if (sharePost.isNotEmpty)
                    // Container(
                    // width: 100,
                    // height: 100,
                    // margin: const EdgeInsets.only(right: 8),
                    // decoration: BoxDecoration(
                    // borderRadius: BorderRadius.circular(10),
                    // image: DecorationImage(
                    //
                    // image:
                    // NetworkImage(sharePost), // Replace with post image
                    // fit: BoxFit.cover,
                    // ),
                    // ),
                    // ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        sharePost,
                        width: 100,
                        height: 100,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            width: 100,
                            height: 100,
                            color: Colors.purple, // fallback purple background
                          );
                        },
                      ),
                    ),
                  SizedBox(
                    width: 5,
                  ),
                  if (sharePost.isNotEmpty)
                    const VerticalDivider(
                      width: 1,
                      thickness: 2,
                      color: Colors.grey,
                    ),
                  SizedBox(
                    width: 5,
                  ),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceVariant,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: TextField(
                        controller: _messageController,
                        maxLines: 4,
                        scrollPhysics: const ClampingScrollPhysics(),
                        decoration: InputDecoration(
                          hintText: "Type a message",
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Stack(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.send),
                        color: theme.colorScheme.primary,
                        onPressed: selectedUsers.isEmpty ? null : _sendMessage,
                      ),
                      if (selectedUsers.isNotEmpty)
                        Positioned(
                          right: 0,
                          top: 0,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 16,
                              minHeight: 16,
                            ),
                            child: Text(
                              selectedUsers.length.toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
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
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.group,
            size: 64,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            "No contacts found",
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Try searching with a different term",
            style: TextStyle(
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoader() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }

  void _initSocket() {
    socket = socketService.connectSocket(senderId);
    socket!.on('messageSenttoMultipleUsers', (msg) {
      Get.to(ChatListScreen());
    });
  }

  void _sendMessage() {
    final messageData = {
      'senderId': senderId,
      'recipientIds': selectedUsers.toList(),
      'isMsgOnly': false,
      'postId': post.id,
      'postPath': sharePost,
      'postLink':
          "${post.type == "Running" || post.type == "Cycling" ? "${Services.shareUrl}share?id=${post.id}&isRunning=true" : ""}",
      'message': _messageController.text,
      'replyTo': null,
    };

    if (socket != null && socket!.connected) {
      socket!.emit('sendMessagetoMultipleUsers', messageData);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Shared with ${selectedUsers.length} ${selectedUsers.length == 1 ? 'contact' : 'contacts'}'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Connection error. Please try again.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}
