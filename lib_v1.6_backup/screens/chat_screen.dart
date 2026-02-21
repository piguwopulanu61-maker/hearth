import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/chat_service.dart';
import '../services/storage_service.dart';
import '../widgets/message_bubble.dart';
import '../widgets/chat_input.dart';
import '../main.dart'; // Import for ThemeNotifier

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final storage = context.read<StorageService>();
    final themeNotifier = context.watch<ThemeNotifier>();
    
    return Scaffold(
      extendBodyBehindAppBar: true, // Allow body to extend behind app bar
      appBar: AppBar(
        backgroundColor: themeNotifier.backgroundPath != null 
            ? Colors.black.withValues(alpha: 0.6) // Semi-transparent if bg image exists
            : null, // Default theme color otherwise
        elevation: 0,
        title: Consumer<ChatService>(
          builder: (context, chatService, child) {
            return GestureDetector(
              onTap: () => Navigator.pushNamed(context, '/sessions'),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Theme.of(context).colorScheme.primary,
                          Theme.of(context).colorScheme.secondary,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.auto_awesome, size: 20, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          chatService.currentSession?.title ?? 'Claude Chat',
                          style: TextStyle(
                            fontWeight: FontWeight.bold, 
                            fontSize: 16,
                            color: themeNotifier.backgroundPath != null ? Colors.white : null,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          '點擊切換對話',
                          style: TextStyle(
                            fontSize: 11, 
                            color: themeNotifier.backgroundPath != null ? Colors.white70 : Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right, 
                    color: themeNotifier.backgroundPath != null ? Colors.white70 : Colors.grey[500]
                  ),
                ],
              ),
            );
          },
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.add_comment_outlined, color: themeNotifier.backgroundPath != null ? Colors.white : null),
            onPressed: () {
              context.read<ChatService>().newSession();
            },
            tooltip: '新對話',
          ),
          IconButton(
            icon: Icon(Icons.settings_outlined, color: themeNotifier.backgroundPath != null ? Colors.white : null),
            onPressed: () => Navigator.pushNamed(context, '/settings'),
            tooltip: '設置',
          ),
        ],
      ),
      body: Container(
        decoration: themeNotifier.backgroundPath != null && File(themeNotifier.backgroundPath!).existsSync()
            ? BoxDecoration(
                image: DecorationImage(
                  image: FileImage(File(themeNotifier.backgroundPath!)),
                  fit: BoxFit.cover,
                  // Removed dimming filter per user request
                ),
              )
            : null,
        child: SafeArea(
          child: Consumer<ChatService>(
            builder: (context, chatService, child) {
              // Scroll to bottom when messages change
              if (chatService.messages.isNotEmpty) {
                _scrollToBottom();
              }

              return Column(
                children: [
                  // Error banner
                  if (chatService.error != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      color: Colors.red.withValues(alpha: 0.8),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline, color: Colors.white),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              chatService.error!,
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.white),
                            onPressed: chatService.clearError,
                          ),
                        ],
                      ),
                    ),
                  
                  // Messages list
                  Expanded(
                    child: chatService.messages.isEmpty
                        ? _buildEmptyState(context, themeNotifier.backgroundPath != null)
                        : ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            itemCount: chatService.messages.length,
                            itemBuilder: (context, index) {
                              final message = chatService.messages[index];
                              return MessageBubble(
                                message: message,
                                isLastMessage: index == chatService.messages.length - 1,
                                userAvatarPath: storage.getUserAvatar(),
                                claudeAvatarPath: storage.getClaudeAvatar(),
                                onDelete: () => _confirmDelete(context, chatService, message.id),
                                onRegenerate: () => _confirmRegenerate(context, chatService, message.id),
                                onEdit: (newContent) => _handleEdit(context, chatService, message.id, newContent),
                              );
                            },
                          ),
                  ),

                  // Loading indicator
                  if (chatService.isLoading)
                    Container(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Claude 正在思考...',
                            style: TextStyle(
                              color: themeNotifier.backgroundPath != null ? Colors.white70 : Colors.grey[400],
                              fontStyle: FontStyle.italic,
                              shadows: themeNotifier.backgroundPath != null ? [
                                const Shadow(blurRadius: 4, color: Colors.black, offset: Offset(0, 1))
                              ] : null,
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Input field
                  ChatInput(
                    onSend: (text, attachments) {
                      chatService.sendMessage(text, attachmentPaths: attachments);
                    },
                    enabled: !chatService.isLoading,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, ChatService chatService, String messageId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('確認刪除'),
        content: const Text('確定要刪除這條消息嗎？此操作不可撤銷。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(
             style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(context);
              chatService.deleteMessage(messageId);
            },
            child: const Text('刪除'),
          ),
        ],
      ),
    );
  }

  void _confirmRegenerate(BuildContext context, ChatService chatService, String messageId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('確認重説'),
        content: const Text('確定要重新生成回覆嗎？這將刪除當前及之後的所有消息。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              chatService.regenerateMessage(messageId);
            },
            child: const Text('確認重説'),
          ),
        ],
      ),
    );
  }

  void _handleEdit(BuildContext context, ChatService chatService, String messageId, String newContent) {
    // Edit action implies handling logic. 
    // Usually edit doesn't require extra confirm if it came from the edit dialog (which has 'Confirm').
    // But modifying history deletes subsequent messages.
    // The Edit Dialog in MessageBubble confirms the *text change*.
    // We should warn about "deleting subsequent messages".
    
    // Check if it's the last message
    final isLast = chatService.messages.last.id == messageId;
    if (isLast) {
       chatService.editMessage(messageId, newContent);
       return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('確認修改'),
        content: const Text('修改此消息將刪除之後的所有對話記錄。確定嗎？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              chatService.editMessage(messageId, newContent);
            },
            child: const Text('確認修改'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool hasBackground) {
    // Determine text colors based on background presence and theme
    final titleColor = hasBackground 
        ? Colors.white 
        : Theme.of(context).brightness == Brightness.dark 
            ? Colors.grey[300] 
            : Colors.grey[800];
            
    final subtitleColor = hasBackground 
        ? Colors.white70 
        : Theme.of(context).brightness == Brightness.dark 
            ? Colors.grey[500] 
            : Colors.grey[600];

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
                  Theme.of(context).colorScheme.secondary.withValues(alpha: 0.3),
                ],
              ),
              borderRadius: BorderRadius.circular(32),
              border: hasBackground ? Border.all(color: Colors.white24) : null,
              boxShadow: hasBackground ? [
                BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 10, spreadRadius: 2)
              ] : null,
            ),
            child: const Icon(
              Icons.auto_awesome,
              size: 48,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            '開始和 Claude 對話',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: titleColor,
              shadows: hasBackground ? [
                const Shadow(blurRadius: 4, color: Colors.black, offset: Offset(0, 2))
              ] : null,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '發送一條消息開始聊天',
            style: TextStyle(
              fontSize: 14,
              color: subtitleColor,
              shadows: hasBackground ? [
                const Shadow(blurRadius: 2, color: Colors.black, offset: Offset(0, 1))
              ] : null,
            ),
          ),
        ],
      ),
    );
  }
}
