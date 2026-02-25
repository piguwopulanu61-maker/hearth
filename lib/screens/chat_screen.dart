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
  bool _showScrollButton = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_scrollListener);
  }

  void _scrollListener() {
    if (!_scrollController.hasClients) return;
    
    // Show button if we are not at the bottom
    final threshold = 200.0;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;
    final isAtBottom = maxScroll - currentScroll <= threshold;
    
    if (isAtBottom && _showScrollButton) {
      setState(() => _showScrollButton = false);
    } else if (!isAtBottom && !_showScrollButton) {
      setState(() => _showScrollButton = true);
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_scrollListener);
    _scrollController.dispose();
    super.dispose();
  }
  
  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(
          _scrollController.position.maxScrollExtent,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final storage = context.read<StorageService>();
    final themeNotifier = context.watch<ThemeNotifier>();
    
    return Scaffold(
      extendBodyBehindAppBar: true, 
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F5F0).withValues(alpha: 0.9),
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => Navigator.pushNamed(context, '/sessions'),
        ),
        title: Consumer<ChatService>(
          builder: (context, chatService, child) {
            String titleName = '';
            if (storage.getShowChatNameInHeader()) {
              final activeChar = storage.getActiveCharacter();
              if (activeChar != null) {
                titleName = activeChar.name;
              } else if (chatService.currentSession != null) {
                titleName = chatService.currentSession!.title;
              } else {
                titleName = '新對話';
              }
            } else {
              titleName = storage.getModelDisplayName();
            }
            
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(titleName),
                if (storage.getShowChatNameInHeader())
                  Text(
                    storage.getModelDisplayName(), 
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.normal,
                      color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
                  ),
              ],
            );
          },
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'character') {
                _showCharacterSelector(context, storage);
              } else if (value == 'preset') {
                _showPresetSelector(context, storage);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'character',
                child: Row(
                  children: [
                    Icon(Icons.person_outline, size: 20),
                    SizedBox(width: 8),
                    Text('切換角色卡'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'preset',
                child: Row(
                  children: [
                    Icon(Icons.account_tree_outlined, size: 20),
                    SizedBox(width: 8),
                    Text('切換提示詞預設'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: _showScrollButton 
          ? Padding(
              padding: const EdgeInsets.only(bottom: 80), // Above input area
              child: SizedBox(
                width: 40,
                height: 40,
                child: FloatingActionButton(
                  onPressed: _scrollToBottom,
                  mini: true,
                  backgroundColor: Theme.of(context).colorScheme.surface.withValues(alpha: 0.9),
                  child: Icon(Icons.arrow_downward, color: Theme.of(context).colorScheme.primary, size: 20),
                ),
              ),
            )
          : null,
      body: Container(
         // ... (existing body code) ...
        decoration: themeNotifier.backgroundPath != null && File(themeNotifier.backgroundPath!).existsSync()
            ? BoxDecoration(
                image: DecorationImage(
                  image: FileImage(File(themeNotifier.backgroundPath!)),
                  fit: BoxFit.cover,
                ),
              )
            : null,
        child: SafeArea(
          child: Consumer<ChatService>(
            builder: (context, chatService, child) {
              // ...
              return Column(
                children: [
                    // ...
                  Expanded(
                    child: Stack(
                      children: [
                        chatService.messages.isEmpty
                            ? _buildEmptyState(context, themeNotifier.backgroundPath != null)
                            : ListView.builder(
                                controller: _scrollController,
                                padding: const EdgeInsets.only(
                                  left: 16,
                                  right: 16,
                                  top: 12,
                                  bottom: 180, // Padding for floating input to avoid obscuring icons
                                ),
                                itemCount: chatService.messages.length,
                                itemBuilder: (context, index) {
                                  final message = chatService.messages[index];
                                  final allMessages = chatService.currentSession!.messages;
                                  final siblings = allMessages.where((m) => m.parentId == message.parentId).toList();
                                  final siblingIndex = siblings.indexWhere((m) => m.id == message.id);
                                  
                                  VoidCallback? onSwipeLeft;
                                  VoidCallback? onSwipeRight;
                                  
                                  if (siblingIndex > 0) {
                                      onSwipeLeft = () => chatService.switchToBranch(siblings[siblingIndex - 1].id);
                                  }
                                  
                                  if (siblingIndex < siblings.length - 1) {
                                      onSwipeRight = () => chatService.switchToBranch(siblings[siblingIndex + 1].id);
                                  }

                                  return MessageBubble(
                                    message: message,
                                    isLastMessage: index == chatService.messages.length - 1,
                                    userAvatarPath: storage.getUserAvatar(),
                                    claudeAvatarPath: storage.getClaudeAvatar(),
                                    onDelete: () => _confirmDelete(context, chatService, message.id),
                                    onRegenerate: () => _confirmRegenerate(context, chatService, message.id),
                                    onEdit: (newContent) => _handleEdit(context, chatService, message.id, newContent),
                                    childCount: siblings.length,
                                    currentSiblingIndex: siblingIndex,
                                    onSwipeLeft: onSwipeLeft,
                                    onSwipeRight: onSwipeRight,
                                  );
                                },
                              ),
                        
                        // Error Banner
                        if (chatService.error != null)
                          Positioned(
                            left: 8,
                            right: 8,
                            bottom: 100,
                            child: GestureDetector(
                              onTap: () {
                                showDialog(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: const Text('錯誤詳情'),
                                    content: SingleChildScrollView(
                                      child: SelectableText(chatService.error ?? ''),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () {
                                          Navigator.pop(ctx);
                                          chatService.clearError();
                                        },
                                        child: const Text('關閉'),
                                      ),
                                    ],
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.red.shade200),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.1),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.error_outline, color: Colors.red.shade700, size: 20),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        chatService.error!,
                                        style: TextStyle(color: Colors.red.shade700, fontSize: 13),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(Icons.arrow_forward_ios, color: Colors.red.shade400, size: 14),
                                  ],
                                ),
                              ),
                            ),
                          ),

                        // Floating Chat Input
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: ChatInput(
                            onSend: (text, attachments) {
                              chatService.sendMessage(text, attachmentPaths: attachments);
                            },
                            onStop: chatService.stopGenerating,
                            enabled: !chatService.isLoading,
                          ),
                        ),

                        // Thinking/Loading Indicator (Simplified)
                        if (chatService.isLoading && chatService.messages.isEmpty)
                          Positioned(
                            top: 20,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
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
        : Colors.grey[800];
            
    final subtitleColor = hasBackground 
        ? Colors.white70 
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

  void _showPresetSelector(BuildContext context, StorageService storage) {
    final presets = storage.loadAllPromptPresets();
    final activeId = storage.getActivePromptPresetId() ?? 'default';

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  '選擇提示詞預設',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              const Divider(height: 1),
              ...presets.map((preset) => ListTile(
                leading: Icon(
                  preset.id == activeId ? Icons.check_circle : Icons.circle_outlined,
                  color: preset.id == activeId ? Theme.of(context).colorScheme.primary : Colors.grey,
                ),
                title: Text(preset.name),
                subtitle: Text('包含 ${preset.blockOrder.where((b) => preset.blockEnabled[b] == true).length} 個區塊'),
                onTap: () async {
                  await storage.saveActivePromptPresetId(preset.id);
                  Navigator.pop(ctx);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('已切換提示詞預設至：${preset.name}')),
                    );
                  }
                },
              )),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  void _showCharacterSelector(BuildContext context, StorageService storage) {
    final characters = storage.loadAllCharacters();
    final activeId = storage.getActiveCharacterId();

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  '選擇角色卡',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    ...characters.map((char) => ListTile(
                      leading: Icon(
                        char.id == activeId ? Icons.check_circle : Icons.circle_outlined,
                        color: char.id == activeId ? Theme.of(context).colorScheme.primary : Colors.grey,
                      ),
                      title: Text(char.name),
                      subtitle: Text(
                        char.description.isNotEmpty ? char.description : '無描述',
                        maxLines: 1, 
                        overflow: TextOverflow.ellipsis
                      ),
                      onTap: () async {
                        await storage.setActiveCharacter(char.id);
                        Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('已切換角色卡至：${char.name}')),
                          );
                          setState(() {}); // Update the AppBar title
                        }
                      },
                    )),
                    if (characters.isNotEmpty)
                      ListTile(
                        leading: const Icon(Icons.person_off_outlined, color: Colors.grey),
                        title: const Text('停用角色卡', style: TextStyle(color: Colors.grey)),
                        onTap: () async {
                          await storage.setActiveCharacter(null);
                          Navigator.pop(ctx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('已停用角色卡')),
                            );
                            setState(() {}); // Update the AppBar title
                          }
                        },
                      ),
                    if (characters.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Text(
                          '還沒有任何角色卡，請先到設定中建立或匯入喔。', 
                          style: TextStyle(color: Colors.grey),
                          textAlign: TextAlign.center,
                        )
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
