import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_markdown_latex/flutter_markdown_latex.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:provider/provider.dart';
import '../models/message.dart';
import '../services/storage_service.dart';
import '../main.dart';

class MessageBubble extends StatelessWidget {
  final Message message;
  final bool isLastMessage;
  final String? userAvatarPath;
  final String? claudeAvatarPath;
  final VoidCallback? onDelete;
  final VoidCallback? onRegenerate;
  final Function(String)? onEdit;
  final int childCount;
  final int currentSiblingIndex;
  final VoidCallback? onSwipeLeft;
  final VoidCallback? onSwipeRight;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isLastMessage,
    this.userAvatarPath,
    this.claudeAvatarPath,
    this.onDelete,
    this.onRegenerate,
    this.onEdit,
    this.childCount = 1,
    this.currentSiblingIndex = 0,
    this.onSwipeLeft,
    this.onSwipeRight,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    final themeNotifier = context.watch<ThemeNotifier>();
    final hideUserProfile = themeNotifier.hideUserProfile;
    final userMessageRightAlign = themeNotifier.userMessageRightAlign;
    
    final bool aiLikeUser = !isUser && themeNotifier.aiBubbleLikeUser;
    final bool styledLikeUser = isUser || aiLikeUser;

    final alignLeft = !isUser || !userMessageRightAlign;

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: alignLeft ? CrossAxisAlignment.start : CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: alignLeft ? MainAxisAlignment.start : MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (alignLeft) ...[
                if (!isUser && !hideUserProfile) ...[
                  _buildAvatar(context, false),
                  const SizedBox(width: 12),
                ] else if (!hideUserProfile) ...[
                  _buildAvatar(context, true),
                  const SizedBox(width: 12),
                ] else ...[
                  const SizedBox(width: 8),
                ],
              ],

              Flexible(
                child: Column(
                  crossAxisAlignment: alignLeft ? CrossAxisAlignment.start : CrossAxisAlignment.end,
                  children: [
                    if (context.read<StorageService>().getShowSenderNameInBubble()) ...[
                      if (isUser)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6, left: 4, right: 4),
                          child: Text(
                            context.read<StorageService>().getUserDisplayName(),
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[600],
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                      else if (!isUser)
                        Builder(builder: (context) {
                          final storage = context.read<StorageService>();
                          String senderName = storage.getModelDisplayName();
                          final activeChar = storage.getActiveCharacter();
                          if (activeChar != null) {
                            senderName = activeChar.name;
                          }
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6, left: 4, right: 4),
                            child: Text(
                              senderName,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        }),
                    ],
                    
                    // Attachments Display
                    if (message.attachmentPaths.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: alignLeft ? WrapAlignment.start : WrapAlignment.end,
                          children: message.attachmentPaths.map((path) => _buildAttachmentItem(context, path)).toList(),
                        ),
                      ),

                    // Message Content
                    Container(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * (styledLikeUser ? 0.8 : 1.0),
                      ),
                      decoration: BoxDecoration(
                        color: styledLikeUser 
                            ? const Color(0xFFEFEFE9) 
                            : Colors.transparent, 
                        borderRadius: BorderRadius.circular(20),
                        border: styledLikeUser 
                            ? Border.all(color: Colors.black.withValues(alpha: 0.05))
                            : null,
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: styledLikeUser ? 16 : 0, 
                        vertical: styledLikeUser ? 12 : 8
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (message.thinking != null && message.thinking!.isNotEmpty)
                            _ThinkingBlock(thinking: message.thinking!),

                          if (message.toolCalls != null && message.toolCalls!.isNotEmpty && context.watch<ThemeNotifier>().showMemoryStatus)
                            _ToolCallBlock(toolCalls: message.toolCalls!),

                          if (message.content.isNotEmpty)
                              MarkdownBody(
                                data: message.content,
                                selectable: true,
                                softLineBreak: true, // Enables single newline rendering
                                extensionSet: md.ExtensionSet(
                                  [
                                    ...md.ExtensionSet.gitHubFlavored.blockSyntaxes,
                                    LatexBlockSyntax(),
                                  ],
                                  [
                                    ...md.ExtensionSet.gitHubFlavored.inlineSyntaxes,
                                    md.EmojiSyntax(),
                                    LatexInlineSyntax(),
                                  ],
                                ),
                              styleSheet: MarkdownStyleSheet(
                                p: const TextStyle(
                                  fontSize: 16,
                                  height: 1.6,
                                  color: Color(0xFF1A1A1A),
                                ),
                                code: TextStyle(
                                  backgroundColor: Colors.black.withValues(alpha: 0.05),
                                  fontFamily: 'monospace',
                                  fontSize: 14,
                                ),
                                codeblockDecoration: BoxDecoration(
                                  color: styledLikeUser 
                                      ? Colors.black.withValues(alpha: 0.2)
                                      : const Color(0xFFF8F9FA),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                blockquote: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 16,
                                  height: 1.6,
                                ),
                                blockquoteDecoration: BoxDecoration(
                                  border: Border(
                                    left: BorderSide(
                                      color: Colors.grey[300]!,
                                      width: 3,
                                    ),
                                  ),
                                ),
                                blockquotePadding: const EdgeInsets.only(left: 16, top: 4, bottom: 4),
                                horizontalRuleDecoration: BoxDecoration(
                                  border: Border(
                                    top: BorderSide(
                                      color: Colors.black.withValues(alpha: 0.1),
                                      width: 0.8,
                                    ),
                                  ),
                                ),
                              ),
                              builders: {
                                'code': CodeBlockBuilder(context, styledLikeUser),
                                'latex': LatexElementBuilder(
                                  textStyle: const TextStyle(
                                    color: Color(0xFF1A1A1A),
                                  ),
                                ),
                              },
                              inlineSyntaxes: [
                                LatexInlineSyntax(),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (!alignLeft) ...[
                if (!hideUserProfile) ...[
                  const SizedBox(width: 12),
                  _buildAvatar(context, true),
                ] else ...[
                  const SizedBox(width: 8),
                ],
              ],
            ],
          ),
          
          // Action Buttons Row (Simplified & Overflow Safe)
          Padding(
            padding: EdgeInsets.only(
              top: 10, 
              left: alignLeft ? ((!isUser || !hideUserProfile) ? 44 : 8) : 0, 
              right: !alignLeft ? (!hideUserProfile ? 44 : 8) : 0,
            ),
            child: Wrap(
              alignment: alignLeft ? WrapAlignment.start : WrapAlignment.end,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: -4, // Pull icons closer
                        runSpacing: 4,
                        children: [
                          if (isUser)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Text(
                                message.formattedTimestamp,
                                style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                              ),
                            ),
                            
                          if (childCount > 1) 
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Container(
                                height: 24,
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    InkWell(
                                      onTap: onSwipeLeft,
                                      borderRadius: const BorderRadius.horizontal(left: Radius.circular(12)),
                                      child: const Padding(
                                        padding: EdgeInsets.symmetric(horizontal: 6),
                                        child: Icon(Icons.chevron_left_rounded, size: 16),
                                      ),
                                    ),
                                    Text(
                                      '${currentSiblingIndex + 1} / $childCount',
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                    ),
                                    InkWell(
                                      onTap: onSwipeRight,
                                      borderRadius: const BorderRadius.horizontal(right: Radius.circular(12)),
                                      child: const Padding(
                                        padding: EdgeInsets.symmetric(horizontal: 6),
                                        child: Icon(Icons.chevron_right_rounded, size: 16),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            ),
                          
                          _ActionIcon(
                            icon: Icons.copy_rounded,
                            onTap: () {
                               Clipboard.setData(ClipboardData(text: message.content));
                               ScaffoldMessenger.of(context).showSnackBar(
                                 const SnackBar(content: Text('已複製'), duration: Duration(milliseconds: 500)),
                               );
                            },
                          ),
                          
                          if (isUser) ...[
                            _ActionIcon(
                              icon: Icons.edit_outlined,
                              onTap: () => _showEditDialog(context, message.content),
                            ),
                          ],
                          
                          if (!isUser) ...[
                             _ActionIcon(
                               icon: Icons.refresh_rounded,
                               onTap: onRegenerate,
                             ),
                             _ActionIcon(
                               icon: Icons.thumb_up_outlined,
                               onTap: () {}, 
                             ),
                             _ActionIcon(
                               icon: Icons.thumb_down_outlined,
                               onTap: () {}, 
                             ),
                          ],

                          _ActionIcon(
                            icon: Icons.delete_outline_rounded,
                            color: Colors.red[300],
                            onTap: onDelete,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            );
  }
  
  Widget _buildAttachmentItem(BuildContext context, String path) {
    final file = File(path);
    if (!file.existsSync()) return const SizedBox();
    final isImage = path.toLowerCase().endsWith('.jpg') || path.toLowerCase().endsWith('.jpeg') || path.toLowerCase().endsWith('.png') || path.toLowerCase().endsWith('.webp');

    if (isImage) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(file, width: 200, height: 150, fit: BoxFit.cover),
      );
    } else {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(12)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.insert_drive_file, color: Colors.white70),
            const SizedBox(width: 8),
            Text(path.split('/').last, style: const TextStyle(fontSize: 13, color: Colors.white)),
          ],
        ),
      );
    }
  }

  Widget _buildAvatar(BuildContext context, bool isUser) {
    String? avatarPath;
    if (isUser) {
      avatarPath = userAvatarPath;
    } else {
      // Active character avatar takes priority over default model avatar
      final activeChar = context.read<StorageService>().getActiveCharacter();
      if (activeChar != null && activeChar.avatarPath != null && File(activeChar.avatarPath!).existsSync()) {
        avatarPath = activeChar.avatarPath;
      } else {
        avatarPath = claudeAvatarPath;
      }
    }
    if (avatarPath != null && File(avatarPath).existsSync()) {
      return ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(File(avatarPath), width: 32, height: 32, fit: BoxFit.cover));
    }
    return Container(
      width: 32, height: 32,
      decoration: BoxDecoration(color: isUser ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.2) : const Color(0xFFDA7756), borderRadius: BorderRadius.circular(8)),
      alignment: Alignment.center,
      child: Icon(isUser ? Icons.person : Icons.auto_awesome, size: 20, color: isUser ? Theme.of(context).colorScheme.primary : Colors.white),
    );
  }
}

class _ActionIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final Color? color;

  const _ActionIcon({required this.icon, this.onTap, this.color});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, size: 18, color: color ?? Colors.grey[500]),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 28, minHeight: 28), // Reduced from 32
      onPressed: onTap,
    );
  }
}

class _ThinkingBlock extends StatefulWidget {
  final String thinking;
  const _ThinkingBlock({required this.thinking});
  @override
  State<_ThinkingBlock> createState() => _ThinkingBlockState();
}

class _ThinkingBlockState extends State<_ThinkingBlock> {
  bool _isExpanded = false;
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white, 
                borderRadius: BorderRadius.circular(20), 
                border: Border.all(color: Colors.black.withValues(alpha: 0.1)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 8, height: 8, margin: const EdgeInsets.only(right: 8), decoration: const BoxDecoration(color: Colors.orange, shape: BoxShape.circle)),
                  Text('思考過程', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.grey[600])),
                  const SizedBox(width: 4),
                  Icon(_isExpanded ? Icons.expand_less : Icons.expand_more, size: 16, color: Colors.grey[500]),
                ],
              ),
            ),
          ),
          if (_isExpanded)
            Container(
              margin: const EdgeInsets.only(top: 8, left: 4), padding: const EdgeInsets.only(left: 12),
              decoration: BoxDecoration(border: Border(left: BorderSide(color: Colors.orange.withValues(alpha: 0.3), width: 2))),
              child: SelectableText(widget.thinking, style: TextStyle(fontSize: 14, height: 1.5, color: Colors.grey[700], fontStyle: FontStyle.italic)),
            ),
        ],
      ),
    );
  }
}

class _ToolCallBlock extends StatelessWidget {
  final List<Map<String, dynamic>> toolCalls;
  const _ToolCallBlock({required this.toolCalls});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: toolCalls.map((call) {
        final name = call['name'] as String;
        final input = call['input'] as Map<String, dynamic>?;
        
        String actionText = '調用工具';
        String iconText = '🛠️';
        String previewText = '';

        if (name == 'create_memory') {
          actionText = '創建了記憶';
          iconText = '🧠';
          previewText = input?['content'] ?? '';
        } else if (name == 'update_memory') {
          actionText = '更新了記憶';
          iconText = '🔄';
          previewText = input?['content'] ?? '';
        } else if (name == 'delete_memory') {
          actionText = '刪除了記憶';
          iconText = '🗑️';
          previewText = 'ID: ${input?['id'] ?? ''}';
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.blue.withValues(alpha: 0.1)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(iconText, style: const TextStyle(fontSize: 14)),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '$actionText${previewText.isNotEmpty ? "：${_truncate(previewText)}" : ""}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Colors.blue[600],
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  String _truncate(String text) {
    if (text.length <= 20) return text;
    return '${text.substring(0, 20)}...';
  }
}

class CodeBlockBuilder extends MarkdownElementBuilder {
  final BuildContext context;
  final bool isUser;
  CodeBlockBuilder(this.context, this.isUser);
  @override
  Widget? visitElementAfter(var element, TextStyle? preferredStyle) {
    var language = '';
    if (element.attributes['class'] != null) {
      String lg = element.attributes['class'] as String;
      language = lg.substring(9);
    }
    final textContent = element.textContent;
    
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: isUser 
            ? Colors.black.withValues(alpha: 0.03) 
            : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.black.withValues(alpha: 0.08),
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              language.isEmpty ? 'CODE' : language.toUpperCase(),
              style: TextStyle(
                color: Colors.grey[400],
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SelectableText(
              textContent,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 13,
                height: 1.5,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

extension _MessageBubbleMethods on MessageBubble {
  void _showEditDialog(BuildContext context, String currentContent) {
    final controller = TextEditingController(text: currentContent);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('修改消息'),
        content: TextField(controller: controller, maxLines: 5, decoration: const InputDecoration(border: OutlineInputBorder())),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              if (onEdit != null) onEdit!(controller.text);
            },
            child: const Text('確認修改'),
          ),
        ],
      ),
    );
  }
}
