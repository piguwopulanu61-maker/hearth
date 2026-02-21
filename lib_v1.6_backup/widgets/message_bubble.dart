import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../models/message.dart';

class MessageBubble extends StatelessWidget {
  final Message message;
  final bool isLastMessage;
  final String? userAvatarPath;
  final String? claudeAvatarPath;
  final VoidCallback? onDelete;
  final VoidCallback? onRegenerate;
  final Function(String)? onEdit;

  const MessageBubble({
    super.key,
    required this.message,
    required this.isLastMessage,
    this.userAvatarPath,
    this.claudeAvatarPath,
    this.onDelete,
    this.onRegenerate,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isUser) _buildAvatar(context, false),
              if (!isUser) const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                  children: [
                    // Sender Name
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4, left: 4, right: 4),
                      child: Text(
                        isUser ? '你' : 'Claude',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                          fontWeight: FontWeight.w500,
                          shadows: [
                            Shadow(
                              offset: const Offset(0, 1),
                              blurRadius: 2,
                              color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.1),
                            ),
                          ],
                        ),
                      ),
                    ),
                    
                    // Attachments Display
                    if (message.attachmentPaths.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: isUser ? WrapAlignment.end : WrapAlignment.start,
                          children: message.attachmentPaths.map((path) => _buildAttachmentItem(context, path)).toList(),
                        ),
                      ),

                    // Message Content
                    Container(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.85,
                      ),
                      decoration: BoxDecoration(
                        // Increased opacity for better visibility on custom backgrounds
                        color: isUser 
                            ? theme.colorScheme.primary.withValues(alpha: 0.85) // Was 0.15, now 0.85 for visibility
                            : (isDark ? const Color(0xFF1E1E2E).withValues(alpha: 0.9) : Colors.white.withValues(alpha: 0.9)),
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(20),
                          topRight: const Radius.circular(20),
                          bottomLeft: Radius.circular(isUser ? 20 : 4),
                          bottomRight: Radius.circular(isUser ? 4 : 20),
                        ),
                        boxShadow: [
                           BoxShadow(
                             color: Colors.black.withValues(alpha: 0.1),
                             blurRadius: 4,
                             offset: const Offset(0, 2),
                           )
                        ],
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (message.thinking != null && message.thinking!.isNotEmpty)
                            _ThinkingBlock(thinking: message.thinking!),

                          // Main Text Content
                          // Only show if there is content (might be empty if only processing attachments?)
                          // But usually there's always at least some text or we show nothing.
                          if (message.content.isNotEmpty)
                            MarkdownBody(
                              data: message.content,
                              selectable: true,
                              styleSheet: MarkdownStyleSheet(
                                p: TextStyle(
                                  fontSize: 15,
                                  height: 1.5,
                                  color: isUser 
                                      ? Colors.white // User text is white on primary color
                                      : (isDark ? Colors.grey[200] : Colors.black87),
                                ),
                                code: TextStyle(
                                  backgroundColor: isUser 
                                      ? Colors.black.withValues(alpha: 0.2)
                                      : (isDark ? const Color(0xFF252542) : Colors.grey[200]),
                                  fontFamily: 'monospace',
                                  fontSize: 14,
                                  color: isUser ? Colors.white : null,
                                ),
                                codeblockDecoration: BoxDecoration(
                                  color: isUser 
                                      ? Colors.black.withValues(alpha: 0.2)
                                      : (isDark ? const Color(0xFF151520) : const Color(0xFFF8F9FA)),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              builders: {
                                'code': CodeBlockBuilder(context, isUser),
                              },
                            ),
                        ],
                      ),
                    ),

                    // Action Buttons Row
                    Padding(
                      padding: const EdgeInsets.only(top: 4, left: 4, right: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Copy Button (Always available)
                          _ActionButton(
                            icon: Icons.copy_rounded,
                            label: '複製',
                            onTap: () {
                               Clipboard.setData(ClipboardData(text: message.content));
                               ScaffoldMessenger.of(context).showSnackBar(
                                 const SnackBar(content: Text('已複製'), duration: Duration(milliseconds: 500)),
                               );
                            },
                          ),
                          
                          if (isUser) ...[
                            const SizedBox(width: 8),
                            _ActionButton(
                              icon: Icons.edit_outlined,
                              label: '修改',
                              onTap: () {
                                // Show edit dialog
                                _showEditDialog(context, message.content);
                              },
                            ),
                          ],
                          
                          if (!isUser) ...[
                             const SizedBox(width: 8),
                             _ActionButton(
                               icon: Icons.refresh_rounded,
                               label: '重説',
                               onTap: onRegenerate,
                             ),
                          ],

                          const SizedBox(width: 8),
                          _ActionButton(
                            icon: Icons.delete_outline_rounded,
                            label: '刪除',
                            color: Colors.red[300],
                            onTap: onDelete,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (isUser) const SizedBox(width: 12),
              if (isUser) _buildAvatar(context, true),
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildAttachmentItem(BuildContext context, String path) {
    final isImage = path.toLowerCase().endsWith('.jpg') || 
                  path.toLowerCase().endsWith('.jpeg') || 
                  path.toLowerCase().endsWith('.png') ||
                  path.toLowerCase().endsWith('.webp');
    final file = File(path);
    final exists = file.existsSync();

    if (!exists) return const SizedBox();

    if (isImage) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(
          file,
          width: 200,
          height: 150,
          fit: BoxFit.cover,
        ),
      );
    } else {
      return Container(
        width: 200,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white24),
        ),
        child: Row(
          children: [
            const Icon(Icons.insert_drive_file, color: Colors.white70),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                path.split('/').last,
                style: const TextStyle(fontSize: 13, color: Colors.white),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildAvatar(BuildContext context, bool isUser) {
    final avatarPath = isUser ? userAvatarPath : claudeAvatarPath;
    
    // Check if custom avatar exists
    if (avatarPath != null && File(avatarPath).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.file(
          File(avatarPath),
          width: 32,
          height: 32,
          fit: BoxFit.cover,
        ),
      );
    }
    
    // Default avatar
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: isUser 
            ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.2)
            : const Color(0xFFDA7756),
        borderRadius: BorderRadius.circular(8),
      ),
      alignment: Alignment.center,
      child: isUser
          ? Icon(Icons.person, size: 20, color: Theme.of(context).colorScheme.primary)
          : const Icon(Icons.auto_awesome, size: 20, color: Colors.white),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? Colors.black.withValues(alpha: 0.2) : Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.grey[300]!,
        ),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent, // Remove line
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          dense: true,
          shape: Border.all(color: Colors.transparent),
          initiallyExpanded: false,
          onExpansionChanged: (expanded) {
            setState(() {
              _isExpanded = expanded;
            });
          },
          title: Row(
            children: [
              Icon(
                Icons.psychology, 
                size: 16, 
                color: _isExpanded ? Theme.of(context).colorScheme.primary : Colors.grey[500]
              ),
              const SizedBox(width: 8),
              Text(
                '思考過程',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: _isExpanded ? Theme.of(context).colorScheme.primary : Colors.grey[500],
                ),
              ),
              const Spacer(),
              if (!_isExpanded)
                Text(
                  '${widget.thinking.length} 字',
                  style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                ),
            ],
          ),
          children: [
            Container(
              alignment: Alignment.centerLeft,
              child: Text(
                widget.thinking,
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? Colors.grey[400] : Colors.grey[700],
                  fontStyle: FontStyle.italic,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              color: isUser 
                  ? Colors.black.withValues(alpha: 0.3)
                  : (isDark ? Colors.black38 : Colors.grey[300]),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    language.isEmpty ? 'code' : language,
                    style: TextStyle(
                      color: isUser ? Colors.white70 : Colors.grey[600],
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: textContent));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('已複製代碼'), duration: Duration(seconds: 1)),
                      );
                    },
                    child: Row(
                      children: [
                        Icon(Icons.copy, size: 14, color: isUser ? Colors.white70 : Colors.grey[600]),
                        const SizedBox(width: 4),
                        Text(
                          '複製',
                          style: TextStyle(color: isUser ? Colors.white70 : Colors.grey[600], fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              color: isUser 
                  ? Colors.black.withValues(alpha: 0.2)
                  : (isDark ? const Color(0xFF151520) : const Color(0xFFF8F9FA)),
              child: SelectableText(
                textContent,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 13,
                  color: isUser ? Colors.white : (isDark ? Colors.grey[300] : Colors.black87),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color? color;

  const _ActionButton({
    required this.icon,
    required this.label,
    this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final contentColor = color ?? (isDark ? Colors.grey[500] : Colors.grey[600]);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(
          children: [
            Icon(icon, size: 14, color: contentColor),
            const SizedBox(width: 2),
            Text(
              label,
              style: TextStyle(fontSize: 10, color: contentColor),
            ),
          ],
        ),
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
        content: TextField(
          controller: controller,
          maxLines: 5,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              if (onEdit != null) {
                onEdit!(controller.text);
              }
            },
            child: const Text('確認修改'),
          ),
        ],
      ),
    );
  }
}
