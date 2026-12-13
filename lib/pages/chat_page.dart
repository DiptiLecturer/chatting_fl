
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChatPage extends StatefulWidget {
  final String friendUid;
  final String friendName;

  const ChatPage({
    super.key,
    required this.friendUid,
    required this.friendName,
  });

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final messageController = TextEditingController();

  bool isSending = false;

  final database = FirebaseDatabase.instance;

  final user = FirebaseAuth.instance.currentUser!;

  String get chatId {
    final ids = [user.uid, widget.friendUid]..sort();

    return ids.join('_');
  }

  DatabaseReference get messagesRef =>
      database.ref('chats/$chatId/messages');

  // SEND MESSAGE
  Future<void> sendMessage() async {
    final message = messageController.text.trim();

    if (message.isEmpty || isSending) return;

    setState(() => isSending = true);

    try {
      final newMessage = messagesRef.push();

      await newMessage.set({
        'senderUid': user.uid,
        'senderName': user.email?.split('@').first ?? 'User',
        'receiverUid': widget.friendUid,
        'message': message,
        'timestamp': ServerValue.timestamp,
      });

      messageController.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to send: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isSending = false);
      }
    }
  }

  Future<void> initializeChat() async {
    try {
      final membersRef = database
          .ref('chats/$chatId/members');

      await membersRef.child(user.uid).set(true);

      debugPrint('Chat membership registered successfully');
    } catch (e) {
      debugPrint('Chat initialization error: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    initializeChat();
  }

  @override
  void dispose() {
    messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const CircleAvatar(
              child: Icon(Icons.person),
            ),
            const SizedBox(width: 12),
            Text(widget.friendName),
          ],
        ),
      ),

      body: Column(
        children: [
          // MESSAGE LIST
          Expanded(
            child: StreamBuilder<DatabaseEvent>(
              stream: messagesRef
                  .orderByChild('timestamp')
                  .limitToLast(100)
                  .onValue,

              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Unable to load messages'),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final messages = snapshot.data!.snapshot.children
                    .map((child) {
                  return Map<String, dynamic>.from(
                    child.value as Map,
                  );
                })
                    .toList()
                    .reversed
                    .toList();

                if (messages.isEmpty) {
                  return const Center(
                    child: Text('No messages yet. Say hello!'),
                  );
                }

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(12),
                  itemCount: messages.length,

                  itemBuilder: (context, index) {
                    final msg = messages[index];

                    final isMe =
                        msg['senderUid'] == user.uid;

                    return Align(
                      alignment: isMe
                          ? Alignment.centerRight
                          : Alignment.centerLeft,

                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth:
                          MediaQuery.of(context).size.width * 0.75,
                        ),
                        margin: const EdgeInsets.symmetric(
                          vertical: 6,
                        ),
                        padding: const EdgeInsets.all(12),

                        decoration: BoxDecoration(
                          color: isMe
                              ? Colors.green.shade100
                              : Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(14),
                        ),

                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Text(
                              isMe
                                  ? 'You'
                                  : (msg['senderName'] ?? 'User'),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),

                            const SizedBox(height: 5),

                            Text(
                              msg['message'] ?? '',
                              style: const TextStyle(fontSize: 16),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // MESSAGE INPUT
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border(
                top: BorderSide(color: Colors.grey.shade300),
              ),
            ),

            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: messageController,
                    textCapitalization:
                    TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: 'Type a message...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                    ),
                    onSubmitted: (_) => sendMessage(),
                  ),
                ),

                const SizedBox(width: 8),

                IconButton.filled(
                  onPressed: isSending ? null : sendMessage,
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
