import 'package:dietplanner/Chat/Feeds.dart';
import 'package:dietplanner/Chat/viewChatList.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:socket_io_client/socket_io_client.dart' as socket_io;
import 'package:intl/intl.dart';
import 'dart:async';

import '../GetX/GetXController.dart';
import '../Services/Services.dart';
import '../Share/ShareView.dart';
import 'SocketService.dart';

class ChatTest extends StatefulWidget {
  final String recipientId;
  final String imgepath;
  final String name;
  const ChatTest({
    super.key,
    required this.recipientId,
    required this.imgepath,
    required this.name,
  });

  @override
  _ChatTestState createState() => _ChatTestState();
}

class _ChatTestState extends State<ChatTest> {
  Timer? _debounceTimer;
  String senderId = '';
  String recipientId = '';
  List<Map<String, dynamic>> messages = [];
  TextEditingController messageController = TextEditingController();
  ScrollController scrollController = ScrollController();
  socket_io.Socket? socket;
  final SocketService socketService = SocketService();
  final FoodController childController = Get.find();
  bool _hasText = false;
  int page = 1;
  final int limit = 20;
  bool isLoadingMore = false;
  bool hasMoreMessages = true;
  Map<String, dynamic>? replyingTo;
  String? highlightedMessageId;
  double _swipeOffset = 0.0;
  String? _swipingMessageId;
  final Map<String, GlobalKey> _messageKeys = {};
  bool isRecipientOnline = false;
  final FocusNode _focusNode = FocusNode();
  bool _showEmojiPicker = false;

  @override
  void initState() {
    super.initState();
    setState(() {
      senderId = childController.childId.value;
      recipientId = widget.recipientId;
    });
    _initSocket();
    _loadMsg();
    messageController.addListener(() {
      setState(() {
        _hasText = messageController.text.trim().isNotEmpty;
      });
    });
    scrollController.addListener(() {
      if (scrollController.position.pixels >=
              scrollController.position.maxScrollExtent - 100 &&
          !isLoadingMore &&
          hasMoreMessages) {
        _loadMoreMessages();
      }
    });
  }

  void _initSocket() {
    socket = socketService.connectSocket(senderId);
    if (socket == null) {
      return;
    }
    socket!.onConnect((_) {
      socket!.emit('requestOnlineStatuses', {
        'userIds': [recipientId]
      });
    });
    socket!.on('onlineStatuses', (data) {
      final statuses = List<Map<String, dynamic>>.from(data['statuses']);
      for (var status in statuses) {
        if (status['childId'] == recipientId) {
          setState(() {
            isRecipientOnline = status['isOnline'];
          });
        }
      }
    });
    socket!.on('userOnlineStatus', (data) {
      if (data['childId'] == recipientId) {
        setState(() {
          isRecipientOnline = data['isOnline'];
        });
      }
    });
    socket!.on('newMessage', (msg) {
      print("newMessage");
      print(msg);
      print("messages");
      print(messages);
      setState(() {
        print("recipientId");
        print(recipientId);
        print("msg['senderId']");
        print(msg['senderId'].toString());
        if (msg['senderId'] == recipientId) {
          messages.add(msg);
          // if (msg['recipientId'] != senderId) {
          socket!.emit('markAsSeen', {'messageId': msg['_id']});
          // }
          WidgetsBinding.instance.addPostFrameCallback((_) {
            scrollController.jumpTo(0);
          });
        }
      });
    });
    socket!.on('messageSent', (msg) {
      setState(() {
        messages.add(msg);
        messageController.clear();
        replyingTo = null;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          scrollController.jumpTo(0);
        });
      });
    });
    socket!.on('messageSeen', (seen) {
      setState(() {
        final msg = messages.firstWhere(
          (m) => m['_id'] == seen['messageId'],
          orElse: () => {},
        );
        if (msg.isNotEmpty) {
          msg['seen'] = true;
          msg['seenAt'] = seen['seenAt'];
        }
      });
    });
  }

  Future<void> _loadMsg() async {
    try {
      final newMessages =
          await Services.loadMsg(recipientId.toString(), page, limit);
      setState(() {
        messages = newMessages;
        print(messages.toString());
        print("messages.toString()");

        hasMoreMessages = newMessages.length == limit;
      });
      for (var msg in newMessages) {
        if (msg['senderId'] != senderId && !msg['seen']) {
          socket?.emit('markAsSeen', {'messageId': msg['_id']});
        }
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scrollController.hasClients) {
          scrollController.jumpTo(0);
        }
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading messages: $e')),
      );
    }
  }

  void _scrollToMessage(String messageId) {
    print('Scrolling to message: $messageId');
    final index = messages.indexWhere((msg) => msg['_id'] == messageId);
    print('Scrolling to index: $index');

    if (index != -1) {
      // Message already in current list
      _safeEnsureVisible(messageId);
      _highlightMessage(messageId);
    } else {
      // Not found in current list → load more
      print('Message $messageId not found in current messages');
      final scaffoldMessenger = ScaffoldMessenger.of(context);

      scaffoldMessenger.showSnackBar(
        const SnackBar(
          content: Text('Loading message...'),
          duration: Duration(seconds: 5),
        ),
      );

      _loadMoreMessages(targetMessageId: messageId).then((found) {
        if (!mounted) return;

        scaffoldMessenger.hideCurrentSnackBar();

        if (found) {
          // Scroll again when message is loaded
          _scrollToMessage(messageId);
        } else {
          scaffoldMessenger.showSnackBar(
            const SnackBar(content: Text('Message not found')),
          );
        }
      });
    }
  }

  Future<void> _safeEnsureVisible(String messageId) async {
    final key = _messageKeys[messageId];
    if (key?.currentContext != null) {
      print("Using Scrollable.ensureVisible");
      await Scrollable.ensureVisible(
        key!.currentContext!,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
        alignment: 0.5,
      );
    } else {
      // Delay one frame & retry
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final retryKey = _messageKeys[messageId];
        if (retryKey?.currentContext != null) {
          print("Retrying ensureVisible after frame");
          Scrollable.ensureVisible(
            retryKey!.currentContext!,
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOut,
            alignment: 0.5,
          );
        } else {
          print("Falling back to estimated scroll");
          final index = messages.indexWhere((msg) => msg['_id'] == messageId);
          if (index != -1) {
            final widgetIndex = _calculateWidgetIndex(index);
            final estimatedOffset = _estimateScrollOffset(widgetIndex);
            scrollController.animateTo(
              estimatedOffset,
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOut,
            );
          }
        }
      });
    }
  }

  void _highlightMessage(String messageId) {
    setState(() {
      highlightedMessageId = messageId;
    });
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) {
        setState(() {
          highlightedMessageId = null;
        });
      }
    });
  }

  int _calculateWidgetIndex(int messageIndex) {
    int widgetCount = 0;
    String? lastDate;
    for (int i = 0; i <= messageIndex; i++) {
      final msg = messages[i];
      final messageDate = DateTime.parse(msg['createdAt']).toLocal();
      final dateStr = _formatDate(messageDate);
      if (lastDate != dateStr) {
        widgetCount++; // Date header
        lastDate = dateStr;
      }
      widgetCount++; // Message widget
    }
    return widgetCount;
  }

  double _estimateScrollOffset(int widgetIndex) {
    double estimatedHeight = 0.0;
    String? lastDate;
    int currentWidgetCount = 0;

    for (var msg in messages) {
      final messageDate = DateTime.parse(msg['createdAt']).toLocal();
      final dateStr = _formatDate(messageDate);
      if (lastDate != dateStr) {
        estimatedHeight += 30.0; // Approx header height
        currentWidgetCount++;
        lastDate = dateStr;
      }
      if (currentWidgetCount >= widgetIndex) break;

      // Estimate message height
      final hasReply = msg['replyTo'] != null;
      double messageHeight = 60.0; // Base
      if (hasReply) messageHeight += 30.0;
      if (msg['message'].length > 50) {
        messageHeight += (msg['message'].length / 50).ceil() * 20.0;
      }
      estimatedHeight += messageHeight;
      currentWidgetCount++;
    }

    final maxScrollExtent = scrollController.position.maxScrollExtent;
    return maxScrollExtent - estimatedHeight;
  }

  Future<bool> _loadMoreMessages({String? targetMessageId}) async {
    if (isLoadingMore || (!hasMoreMessages && targetMessageId == null))
      return false;

    setState(() {
      isLoadingMore = true;
    });

    final oldOffset = scrollController.offset;
    page++;

    try {
      final newMessages =
          await Services.loadMsg(recipientId.toString(), page, limit);

      setState(() {
        messages.insertAll(0, newMessages);
        hasMoreMessages = newMessages.length == limit;
        isLoadingMore = false;
      });

      // Adjust scroll to maintain position
      scrollController.jumpTo(oldOffset + (newMessages.length * 60));

      if (targetMessageId != null) {
        final found = messages.any((msg) => msg['_id'] == targetMessageId);
        if (found) return true; // Found
        if (hasMoreMessages) {
          // Keep loading next page
          return await _loadMoreMessages(targetMessageId: targetMessageId);
        } else {
          // No more messages
          return false;
        }
      }
      return true;
    } catch (e) {
      setState(() {
        isLoadingMore = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading more messages: $e')),
      );
      return false;
    }
  }

  void _sendMessageWithDebounce() {
    if (!_hasText || messageController.text.trim().isEmpty) return;

    if (_debounceTimer?.isActive ?? false) return;

    _sendMessage();

    messageController.clear();
    setState(() {
      _hasText = false;
      replyingTo = null;
    });

    // start debounce (1 second)
    _debounceTimer = Timer(const Duration(seconds: 1), () {});
  }

  void _sendMessage() {
    final messageData = {
      'senderId': senderId,
      'recipientId': recipientId,
      'isMsgOnly': true,
      'message': messageController.text.trim(),
      'replyTo': replyingTo != null
          ? {
              '_id': replyingTo!['_id'],
              'message': replyingTo!['message'],
              'senderId': replyingTo!['senderId'],
            }
          : null,
    };

    if (socket != null && socket!.connected) {
      socket!.emit('sendMessage', messageData);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Connection error. Please try again.')),
      );
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDate = DateTime(date.year, date.month, date.day);
    final diffDays = today.difference(messageDate).inDays;

    if (diffDays == 0) return 'Today';
    if (diffDays == 1) return 'Yesterday';
    return DateFormat('MMM dd, yyyy').format(date);
  }

  void _startReply(Map<String, dynamic> message) {
    setState(() {
      replyingTo = message;
    });
  }

  void _cancelReply() {
    setState(() {
      replyingTo = null;
    });
  }

  void _onEmojiSelected(Category? category, Emoji emoji) {
    setState(() {
      messageController.text += emoji.emoji;
      messageController.selection = TextSelection.fromPosition(
        TextPosition(offset: messageController.text.length),
      );
    });
  }

  void _onBackspacePressed() {
    setState(() {
      messageController
        ..text = messageController.text.characters.skipLast(1).toString()
        ..selection = TextSelection.fromPosition(
          TextPosition(offset: messageController.text.length),
        );
    });
  }

  void _toggleKeyboard() {
    setState(() {
      _showEmojiPicker = false;
      _focusNode.requestFocus();
    });
  }

  void _toggleEmojiPicker() {
    setState(() {
      _showEmojiPicker = !_showEmojiPicker;
      if (_showEmojiPicker) {
        _focusNode.unfocus(); // Hide keyboard
      } else {
        _focusNode.requestFocus(); // Show keyboard
      }
    });
  }

  @override
  void dispose() {
    socketService.disconnect();
    messageController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  String getReplyPreview(Map<String, dynamic> replyTo) {
    if (replyTo['senderId'] == senderId) {
      return 'You: ${replyTo['message'].substring(0, replyTo['message'].length > 50 ? 50 : replyTo['message'].length)}';
    }
    return '${widget.name}: ${replyTo['message'].substring(0, replyTo['message'].length > 50 ? 50 : replyTo['message'].length)}';
  }

  @override
  Widget build(BuildContext context) {
    List<Widget> messageWidgets = [];
    String? lastDate;

    for (var msg in messages) {
      print(msg.toString());
      print("msg.toString()");

      final messageDate = DateTime.parse(msg['createdAt']).toLocal();
      final dateStr = _formatDate(messageDate);

      if (lastDate != dateStr) {
        messageWidgets.add(
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Text(
                dateStr,
                style: GoogleFonts.lato(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
            ),
          ),
        );
        lastDate = dateStr;
      }

      final isMe = msg['senderId'] == senderId;
      final isHighlighted = msg['_id'] == highlightedMessageId;
      final isSwiping = msg['_id'] == _swipingMessageId;
      final messageKey = GlobalKey();
      _messageKeys[msg['_id']] = messageKey;

      messageWidgets.add(
        GestureDetector(
          onTap: msg['replyTo'] != null
              ? () => _scrollToMessage(msg['replyTo']['_id'])
              : null,
          onHorizontalDragUpdate: (details) {
            if (details.delta.dx > 0) {
              setState(() {
                _swipingMessageId = msg['_id'];
                _swipeOffset = details.localPosition.dx.clamp(0.0, 50.0);
              });
            }
          },
          onHorizontalDragEnd: (details) {
            if (_swipeOffset > 20) {
              _startReply(msg);
            }
            setState(() {
              _swipingMessageId = null;
              _swipeOffset = 0.0;
            });
          },
          child: Stack(
            children: [
              AnimatedContainer(
                key: messageKey,
                duration: const Duration(milliseconds: 500),
                color: isHighlighted
                    ? Colors.yellow.withOpacity(0.3)
                    : Colors.transparent,
                child: Align(
                  alignment:
                      isMe ? Alignment.centerRight : Alignment.centerLeft,
                  child: Row(
                    mainAxisAlignment:
                        isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // if (!isMe) ...[
                      // Padding(
                      // padding: const EdgeInsets.only(right: 8.0),
                      // child: CircleAvatar(
                      // radius: 15,
                      // backgroundImage: NetworkImage(
                      // SocketService.imgUrl + widget.imgepath),
                      // ),
                      // ),
                      // ],
                      Flexible(
                        child: Transform.translate(
                          offset: Offset(isSwiping ? _swipeOffset : 0.0, 0.0),
                          child: Column(
                            crossAxisAlignment: isMe
                                ? CrossAxisAlignment.end
                                : CrossAxisAlignment.start,
                            children: [
                              if (msg['replyTo'] != null) ...[
                                GestureDetector(
                                  onTap: () =>
                                      _scrollToMessage(msg['replyTo']['_id']),
                                  child: Container(
                                    margin: EdgeInsets.only(
                                      bottom: 2,
                                      left: isMe ? 12 : 8,
                                      right: isMe ? 8 : 12,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: isMe
                                          ? Colors.deepPurple.withOpacity(0.1)
                                          : Colors.deepPurple,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border(
                                        left: BorderSide(
                                          color: isMe
                                              ? Colors.deepPurple
                                              : Colors.grey[400]!,
                                          width: 3,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      getReplyPreview(msg['replyTo']),
                                      style: GoogleFonts.lato(
                                        fontSize: 12,
                                        color: Colors.grey[400],
                                        fontStyle: FontStyle.italic,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ],
                              Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Container(
                                  constraints: BoxConstraints(
                                    maxWidth:
                                        MediaQuery.of(context).size.width * 0.7,
                                  ),
                                  margin: EdgeInsets.only(
                                    top: msg['replyTo'] != null ? 2 : 4,
                                    bottom: 4,
                                    left: isMe ? 12 : 8,
                                    right: isMe ? 8 : 12,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 8, horizontal: 12),
                                  decoration: BoxDecoration(
                                    color: isMe
                                        ? Colors.deepPurple
                                        : Colors.grey[900],
                                    borderRadius: BorderRadius.only(
                                      topLeft: isMe
                                          ? const Radius.circular(12)
                                          : msg['replyTo'] != null
                                              ? const Radius.circular(8)
                                              : const Radius.circular(12),
                                      topRight: isMe
                                          ? msg['replyTo'] != null
                                              ? const Radius.circular(8)
                                              : const Radius.circular(12)
                                          : const Radius.circular(12),
                                      bottomLeft: const Radius.circular(12),
                                      bottomRight: isMe
                                          ? const Radius.circular(8)
                                          : const Radius.circular(12),
                                    ),
                                  ),
                                  child: GestureDetector(
                                    onTap: () {
                                      final Uri uri =
                                          Uri.parse(msg["postLink"]);
                                      final String? isRunningParam =
                                          uri.queryParameters["isRunning"];
                                      Get.to(ShareViewPage(
                                        postId: msg["postId"],
                                        isRunning: isRunningParam == "true",
                                      ));
                                    },
                                    child: Column(
                                      crossAxisAlignment: isMe
                                          ? CrossAxisAlignment.end
                                          : CrossAxisAlignment.start,
                                      children: [
                                        if (msg['postPath'] != null &&
                                            msg['postPath'] != "" &&
                                            msg['postPath'] != "null")
                                          ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            child: Image.network(
                                              msg['postPath'],
                                              width: 300,
                                              height: 400,
                                              fit: BoxFit.cover,
                                              errorBuilder:
                                                  (context, error, stackTrace) {
                                                return Container(
                                                  width: 400,
                                                  height: 400,
                                                  color: Colors
                                                      .purple, // fallback purple background
                                                );
                                              },
                                            ),
                                          ),
                                        if (msg['message'] != null &&
                                            msg['message']
                                                .toString()
                                                .trim()
                                                .isNotEmpty)
                                          msg['postPath'] != null &&
                                                  msg['postPath'] != "" &&
                                                  msg['postPath'] != "null"
                                              ? Align(
                                                  alignment:
                                                      Alignment.centerLeft,
                                                  child: Text(
                                                    msg['message'],
                                                    style: GoogleFonts.lato(
                                                      color: Colors.white,
                                                      fontSize: 16,
                                                    ),
                                                  ),
                                                )
                                              : Text(
                                                  msg['message'],
                                                  style: GoogleFonts.lato(
                                                    color: Colors.white,
                                                    fontSize: 16,
                                                  ),
                                                ),
                                        const SizedBox(height: 4),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              // DateFormat('jm').format(
                                              // DateTime.parse(
                                              // msg['createdAt'])),
                                              DateFormat.jm().format(
                                                  DateTime.parse(
                                                          msg['createdAt'])
                                                      .toLocal()),
                                              style: GoogleFonts.lato(
                                                fontSize: 11,
                                                color: isMe
                                                    ? Colors.white70
                                                    : Colors.grey[600],
                                              ),
                                            ),
                                            if (isMe) ...[
                                              const SizedBox(width: 4),
                                              Icon(
                                                msg['seen']
                                                    ? Icons.done_all
                                                    : Icons.done,
                                                size: 14,
                                                color: msg['seen']
                                                    ? Colors.deepPurple[100]
                                                    : Colors.white70,
                                              ),
                                            ],
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (isLoadingMore) {
      messageWidgets.insert(
        0,
        const Center(child: CircularProgressIndicator()),
      );
    }

    return WillPopScope(
      onWillPop: () {
        Get.to(ChatListScreen());
        return Future.value(true);
      },
      child: SafeArea(
        bottom: true,
        top: true,
        child: Scaffold(
          appBar: AppBar(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            elevation: 0,
            leading: IconButton(
                icon: Icon(Icons.arrow_back,
                    color: Theme.of(context).primaryColor),
                onPressed: () {
                  Get.off(ChatListScreen());
                }),
            title: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundImage:
                      NetworkImage(SocketService.imgUrl + widget.imgepath),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.name,
                      style: TextStyle(
                        color: Theme.of(context).primaryColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      isRecipientOnline ? '● Online' : '● Offline',
                      style: TextStyle(
                        color: isRecipientOnline ? Colors.green : Colors.red,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          body: Column(
            children: [
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  reverse: true,
                  padding:
                      const EdgeInsets.symmetric(vertical: 8, horizontal: 5),
                  itemCount: messageWidgets.length,
                  itemBuilder: (context, index) {
                    return messageWidgets[messageWidgets.length - 1 - index];
                  },
                ),
              ),
              if (replyingTo != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  color: Colors.grey[100],
                  child: Row(
                    children: [
                      Container(
                        width: 2,
                        height: 40,
                        color: replyingTo!['senderId'] == senderId
                            ? Colors.deepPurple
                            : Colors.grey[600],
                        margin: const EdgeInsets.only(right: 8),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              replyingTo!['senderId'] == senderId
                                  ? 'You'
                                  : widget.name,
                              style: GoogleFonts.lato(
                                fontWeight: FontWeight.bold,
                                color: Colors.black,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              replyingTo!['message'],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.lato(
                                color: Colors.grey[600],
                                fontSize: 12,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close,
                            color: Colors.grey, size: 20),
                        onPressed: _cancelReply,
                      ),
                    ],
                  ),
                ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 15.0, vertical: 10),
                child: Container(
                  height: 60,
                  constraints: BoxConstraints(minHeight: 60, maxHeight: 150),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 1.0, vertical: 5),
                        child: GestureDetector(
                          onTap: _toggleEmojiPicker,
                          child: Container(
                            height: 60,
                            width: 60,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.deepPurple,
                            ),
                            child: Icon(
                              _showEmojiPicker
                                  ? Icons.keyboard
                                  : Icons.emoji_emotions_outlined,
                              color: Theme.of(context).primaryColor,
                              size: 30,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: TextField(
                          controller: messageController,
                          focusNode: _focusNode,
                          keyboardType: TextInputType.multiline,
                          textInputAction: TextInputAction.newline,
                          minLines: 1,
                          maxLines: 5,
                          decoration: InputDecoration(
                            hintText:
                                replyingTo != null ? 'Reply...' : 'Message...',
                            hintStyle: TextStyle(color: Colors.grey.shade700),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 12,
                            ),
                          ),
                          onTap: () {
                            if (_showEmojiPicker) {
                              setState(() {
                                _showEmojiPicker = false;
                                _focusNode.requestFocus();
                              });
                            }
                          },
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          transitionBuilder:
                              (Widget child, Animation<double> animation) {
                            final offsetAnimation = Tween<Offset>(
                              begin: const Offset(0.2, 0.0),
                              end: Offset.zero,
                            ).animate(animation);
                            return FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: offsetAnimation,
                                child: child,
                              ),
                            );
                          },
                          child: _hasText
                              ? Container(
                                  key: const ValueKey('send_active'),
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.deepPurple,
                                  ),
                                  child: IconButton(
                                    icon: const Icon(
                                      Icons.send,
                                      color: Colors.white,
                                    ),
                                    onPressed: _sendMessageWithDebounce,
                                  ),
                                )
                              : IconButton(
                                  key: const ValueKey('send_inactive'),
                                  icon: const Icon(
                                    Icons.send,
                                    color: Colors.grey,
                                  ),
                                  onPressed: null,
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Offstage(
                offstage: !_showEmojiPicker,
                child: EmojiPicker(
                  onEmojiSelected: _onEmojiSelected,
                  onBackspacePressed: _onBackspacePressed,
                  config: Config(
                    height: 256,
                    checkPlatformCompatibility: true,
                    viewOrderConfig: const ViewOrderConfig(),
                    emojiViewConfig: EmojiViewConfig(
                      backgroundColor: Colors.black,
                      emojiSizeMax: 28,
                      columns: 8,
                    ),
                    skinToneConfig: const SkinToneConfig(),
                    categoryViewConfig: CategoryViewConfig(
                      backgroundColor: Colors.black,
                      indicatorColor: Colors.deepPurple,
                      iconColorSelected: Colors.deepPurple,
                      iconColor: Colors.white,
                      dividerColor: Colors.grey.shade800,
                      categoryIcons: CategoryIcons(
                        recentIcon: Icons.access_time,
                        smileyIcon: Icons.tag_faces,
                        animalIcon: Icons.pets,
                        foodIcon: Icons.fastfood,
                        activityIcon: Icons.directions_run,
                        travelIcon: Icons.location_city,
                        objectIcon: Icons.lightbulb_outline,
                        symbolIcon: Icons.euro_symbol,
                        flagIcon: Icons.flag,
                      ),
                    ),
                    bottomActionBarConfig: BottomActionBarConfig(
                      backgroundColor: Colors.black,
                      buttonColor: Colors.black,
                      buttonIconColor: Colors.white,
                    ),
                    searchViewConfig: SearchViewConfig(
                      backgroundColor: Colors.black,
                      buttonIconColor: Colors.white,
                      hintText: 'Search emojis...',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
