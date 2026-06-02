import 'dart:io' as io;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import '../models/message.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/storage_service.dart';
import '../widgets/chat_bubble.dart';

class ChatDetailScreen extends StatefulWidget {
  final String chatId;
  final String title;

  const ChatDetailScreen({super.key, required this.chatId, required this.title});

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final _controller = TextEditingController();
  bool _isUploading = false;
  final List<String> _emojis = [
    '😀', '😂', '😍', '👍', '❤️', '🎉', '🔥', '✅',
    '❌', '📚', '✏️', '💯', '🤝', '💬', '📝', '🎓',
  ];

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();
    final me = auth.currentUser;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.attach_file),
            onPressed: _isUploading ? null : _pickFile,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<Message>>(
              stream: context.read<FirestoreService>().getMessages(widget.chatId),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final messages = snapshot.data ?? <Message>[];
                if (messages.isEmpty) {
                  return const Center(child: Text('No messages yet'));
                }
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[messages.length - 1 - index];
                    return _buildMessageBubble(msg, me?.id);
                  },
                );
              },
            ),
          ),
          if (_isUploading)
            const LinearProgressIndicator(),
          SafeArea(
            top: false,
            child: Column(
              children: [
                _buildEmojiPicker(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.emoji_emotions_outlined),
                        onPressed: () => setState(() {}),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          minLines: 1,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            hintText: 'Type your message',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: _isUploading ? null : () => _send(context),
                        icon: const Icon(Icons.send_rounded),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(Message msg, String? myId) {
    final isMe = msg.senderId == myId;
    if (msg.isFile) {
      return Card(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: ListTile(
          leading: Icon(
            _getFileIcon(msg.fileType),
            color: isMe ? Colors.blue : Colors.green,
          ),
          title: Text(msg.text.isEmpty ? 'File' : msg.text),
          subtitle: Text(msg.fileType ?? 'Unknown'),
          trailing: const Icon(Icons.download),
          onTap: () => _openFile(msg.fileUrl),
        ),
      );
    }
    return ChatBubble(text: msg.text, isMe: isMe);
  }

  IconData _getFileIcon(String? fileType) {
    if (fileType == null) return Icons.insert_drive_file;
    switch (fileType.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'jpg':
      case 'jpeg':
      case 'png':
        return Icons.image;
      case 'doc':
      case 'docx':
        return Icons.description;
      default:
        return Icons.insert_drive_file;
    }
  }

  Widget _buildEmojiPicker() {
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _emojis.length,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: GestureDetector(
              onTap: () {
                _controller.text += _emojis[index];
              },
              child: Text(
                _emojis[index],
                style: const TextStyle(fontSize: 24),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'doc', 'docx'],
        withData: kIsWeb,
      );

      if (result != null && result.files.isNotEmpty) {
        setState(() => _isUploading = true);
        final file = result.files.single;
        final storage = StorageService();
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final fileExtension = file.name.split('.').last.toLowerCase();
        final path = 'chats/${widget.chatId}/$timestamp.$fileExtension';

        String fileUrl;
        if (kIsWeb) {
          final bytes = file.bytes;
          if (bytes != null) {
            fileUrl = await storage.uploadFile(path, bytes);
          } else {
            throw Exception('File bytes are empty');
          }
        } else {
          final filePath = file.path;
          if (filePath != null) {
            fileUrl = await storage.uploadFile(path, io.File(filePath));
          } else {
            throw Exception('File path is null');
          }
        }

        final user = context.read<AuthService>().currentUser;
        if (user != null) {
          final id = DateTime.now().millisecondsSinceEpoch.toString();
          await context.read<FirestoreService>().sendFileMessage(
                widget.chatId,
                Message(
                  id: id,
                  senderId: user.id,
                  text: 'Sent a file',
                  timestamp: DateTime.now(),
                ),
                fileUrl,
                fileExtension,
              );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to upload file: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  Future<void> _openFile(String? fileUrl) async {
    if (fileUrl != null) {
      // Open file in browser
      // For web, we can use launchUrl
      // For mobile, we can use open_file package
      print('Opening file: $fileUrl');
    }
  }

  Future<void> _send(BuildContext context) async {
    final text = _controller.text.trim();
    final user = context.read<AuthService>().currentUser;
    if (text.isEmpty || user == null) {
      return;
    }
    _controller.clear();
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    await context.read<FirestoreService>().sendMessage(
          widget.chatId,
          Message(
            id: id,
            senderId: user.id,
            text: text,
            timestamp: DateTime.now(),
          ),
        );
  }
}
