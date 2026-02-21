import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../services/storage_service.dart';
import '../services/chat_service.dart';
import '../main.dart'; // Import for ThemeNotifier

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _apiKeyController = TextEditingController();
  final _apiBaseUrlController = TextEditingController();
  final _apiPathController = TextEditingController();
  final _modelNameController = TextEditingController();
  final _systemPromptController = TextEditingController();
  bool _obscureApiKey = true;
  bool _isLoading = true;
  double _contextLimit = 20;
  String? _userAvatarPath;
  String? _claudeAvatarPath;
  bool _streamResponse = false;
  
  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final storage = context.read<StorageService>();
    final apiKey = await storage.getApiKey();
    
    setState(() {
      _apiKeyController.text = apiKey ?? '';
      _apiBaseUrlController.text = storage.getApiBaseUrl();
      _apiPathController.text = storage.getApiPath();
      _modelNameController.text = storage.getModelName();
      _systemPromptController.text = storage.getSystemPrompt();
      _contextLimit = storage.getContextLimit().toDouble();
      _userAvatarPath = storage.getUserAvatar();
      _claudeAvatarPath = storage.getClaudeAvatar();
      _streamResponse = storage.getStreamResponse();
      _isLoading = false;
    });
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _apiBaseUrlController.dispose();
    _apiPathController.dispose();
    _modelNameController.dispose();
    _systemPromptController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final themeNotifier = context.watch<ThemeNotifier>();
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('設置'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Theme Mode Section (Light/Dark/System)
            _buildSectionHeader('外觀設置', Icons.brightness_6),
            const SizedBox(height: 8),
            _buildCard(
              child: Column(
                children: [
                  // Theme Mode
                  ListTile(
                    title: const Text('主題模式'),
                    subtitle: Text(_getThemeModeName(themeNotifier.themeMode)),
                    trailing: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: _getThemeModeIndex(themeNotifier.themeMode),
                        icon: const Icon(Icons.arrow_drop_down),
                        items: const [
                          DropdownMenuItem(value: 0, child: Text('跟隨系統')),
                          DropdownMenuItem(value: 1, child: Text('日間模式')),
                          DropdownMenuItem(value: 2, child: Text('夜間模式')),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            themeNotifier.setThemeMode(value);
                          }
                        },
                      ),
                    ),
                  ),
                  const Divider(),
                  // Theme Color
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '主題顏色',
                          style: TextStyle(fontSize: 14),
                        ),
                        const SizedBox(height: 12),
                        _buildThemeColorPicker(),
                      ],
                    ),
                  ),
                  const Divider(),
                  // Background Image
                  ListTile(
                    title: const Text('聊天背景'),
                    subtitle: Text(
                      themeNotifier.backgroundPath != null ? '已設置自定義背景' : '默認背景',
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6)),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (themeNotifier.backgroundPath != null)
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () => themeNotifier.setBackgroundPath(null),
                            tooltip: '清除背景',
                          ),
                        IconButton(
                          icon: const Icon(Icons.image),
                          onPressed: () => _pickBackgroundImage(themeNotifier),
                          tooltip: '選擇背景圖',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Avatar Section
            _buildSectionHeader('頭像設置', Icons.face),
            const SizedBox(height: 8),
            _buildCard(
              child: Column(
                children: [
                  _buildAvatarSetting(
                    title: '我的頭像',
                    avatarPath: _userAvatarPath,
                    defaultIcon: Icons.person,
                    onPick: () => _pickAvatar(isUser: true),
                    onClear: () => _clearAvatar(isUser: true),
                  ),
                  const Divider(),
                  _buildAvatarSetting(
                    title: 'Claude 頭像',
                    avatarPath: _claudeAvatarPath,
                    defaultIcon: Icons.auto_awesome,
                    onPick: () => _pickAvatar(isUser: false),
                    onClear: () => _clearAvatar(isUser: false),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // API Settings Section
            _buildSectionHeader('API 設置', Icons.api),
            const SizedBox(height: 8),
            _buildCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'API Key',
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6), fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _apiKeyController,
                    obscureText: _obscureApiKey,
                    decoration: InputDecoration(
                      hintText: 'sk-ant-... 或 sk-or-...',
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureApiKey
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscureApiKey = !_obscureApiKey;
                          });
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'API Base URL',
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6), fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _apiBaseUrlController,
                    decoration: const InputDecoration(
                      hintText: 'https://api.anthropic.com',
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'API Path',
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6), fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _apiPathController,
                    decoration: const InputDecoration(
                      hintText: '/v1/messages',
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '模型名稱',
                        style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6), fontSize: 14),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _modelNameController.text = 'claude-opus-4-5-20251101-thinking';
                          });
                        },
                        child: const Text('使用最新 Opus'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _modelNameController,
                    decoration: const InputDecoration(
                      hintText: 'claude-sonnet-4-20250514',
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'OpenRouter: anthropic/claude-sonnet-4',
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5), fontSize: 12),
                  ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '串流輸出 (Stream)',
                                style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 16),
                              ),
                              Switch(
                                value: _streamResponse,
                                onChanged: (value) {
                                  setState(() {
                                    _streamResponse = value;
                                  });
                                  context.read<StorageService>().saveStreamResponse(value);
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _saveApiSettings,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Theme.of(context).colorScheme.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                '保存 API 設置',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Quick setup buttons
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: _setAnthropicDefaults,
                                  child: const Text('Anthropic 默認'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: _setOpenRouterDefaults,
                                  child: const Text('OpenRouter 默認'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
        
                    const SizedBox(height: 24),
        
                    // Context Limit Section
                    _buildSectionHeader('上下文限制', Icons.history),
                    const SizedBox(height: 8),
                    _buildCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '最近消息數量',
                                style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6), fontSize: 14),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${_contextLimit.toInt()} 條',
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Slider(
                            value: _contextLimit,
                            min: 2,
                            max: 100,
                            divisions: 49,
                            label: '${_contextLimit.toInt()} 條',
                            onChanged: (value) {
                              setState(() {
                                _contextLimit = value;
                              });
                            },
                            onChangeEnd: (value) async {
                              final storage = context.read<StorageService>();
                              await storage.saveContextLimit(value.toInt());
                            },
                          ),
                          Text(
                            '只有最近 ${_contextLimit.toInt()} 條消息會作為上下文發送給模型，節省 token 用量',
                            style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5), fontSize: 12),
                          ),
                        ],
                      ),
                    ),
        
                    const SizedBox(height: 24),
        
                    // System Prompt Section
                    _buildSectionHeader('系統提示詞', Icons.psychology),
                    const SizedBox(height: 8),
                    _buildCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '自定義 Claude 的行為和人設',
                            style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6), fontSize: 14),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _systemPromptController,
                            maxLines: 5,
                            decoration: const InputDecoration(
                              hintText: '例如：你是一個友善的助手...',
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _saveSystemPrompt,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Theme.of(context).colorScheme.secondary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                '保存系統提示詞',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
        
                    const SizedBox(height: 24),
        
                    // Data Management Section
                    _buildSectionHeader('數據管理', Icons.folder_outlined),
                    const SizedBox(height: 8),
                    _buildCard(
                      child: Column(
                        children: [
                          ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.blue.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.save_alt, color: Colors.blue),
                            ),
                            title: const Text('導出當前對話'),
                            subtitle: Text(
                              '保存為 JSON 文件',
                              style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
                            ),
                            onTap: _exportChat,
                          ),
                          const Divider(),
                          ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.green.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.folder_open, color: Colors.green),
                            ),
                            title: const Text('導入對話'),
                            subtitle: Text(
                              '從 JSON 文件導入',
                              style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
                            ),
                            onTap: _importChat,
                          ),
                        ],
                      ),
                    ),
        
                    const SizedBox(height: 24),
        
                    // About Section
                    _buildSectionHeader('關於', Icons.info_outline),
                    const SizedBox(height: 8),
                    _buildCard(
                      child: Column(
                        children: [
                          ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Theme.of(context).colorScheme.primary,
                                    Theme.of(context).colorScheme.secondary,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.auto_awesome, color: Colors.white),
                            ),
                            title: const Text('Claude Chat'),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '版本 1.1.0',
                                  style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '開發者: 烏龍椰子冰 🥥',
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.primary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '技術支持: Claude Opus 4.5 🤖✨ & Gemini 3 Pro 🚀',
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                            isThreeLine: true,
                          ),
                        ],
                      ),
                    ),
          ],
        ),
      ),
    );
  }

  String _getThemeModeName(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.system: return '跟隨系統';
      case ThemeMode.light: return '日間模式';
      case ThemeMode.dark: return '夜間模式';
    }
  }
  
  int _getThemeModeIndex(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.system: return 0;
      case ThemeMode.light: return 1;
      case ThemeMode.dark: return 2;
    }
  }

  Widget _buildThemeColorPicker() {
    return Consumer<ThemeNotifier>(
      builder: (context, themeNotifier, child) {
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: List.generate(ThemeColors.presets.length, (index) {
            final preset = ThemeColors.presets[index];
            final isSelected = themeNotifier.colorIndex == index;
            final isDark = Theme.of(context).brightness == Brightness.dark;
            
            return GestureDetector(
              onTap: () {
                themeNotifier.setColorIndex(index);
              },
              child: Column(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          preset['primary'] as Color,
                          preset['secondary'] as Color,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: isSelected 
                          ? Border.all(color: isDark ? Colors.white : Colors.black, width: 3) 
                          : null,
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: (preset['primary'] as Color).withValues(alpha: 0.5),
                                blurRadius: 12,
                                spreadRadius: 2,
                              ),
                            ]
                          : null,
                    ),
                    child: isSelected 
                        ? Icon(Icons.check, color: Colors.white, size: 24) 
                        : null,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    preset['name'] as String,
                    style: TextStyle(
                      fontSize: 11,
                      color: isSelected 
                        ? Theme.of(context).colorScheme.onSurface
                        : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            );
          }),
        );
      },
    );
  }

  Widget _buildAvatarSetting({
    required String title,
    required String? avatarPath,
    required IconData defaultIcon,
    required VoidCallback onPick,
    required VoidCallback onClear,
  }) {
    return ListTile(
      leading: avatarPath != null && File(avatarPath).existsSync()
          ? ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(
                File(avatarPath),
                width: 48,
                height: 48,
                fit: BoxFit.cover,
              ),
            )
          : Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                defaultIcon,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
      title: Text(title),
      subtitle: Text(
        avatarPath != null ? '已設置自定義頭像' : '使用默認頭像',
        style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.photo_library),
            onPressed: onPick,
            tooltip: '選擇圖片',
          ),
          if (avatarPath != null)
            IconButton(
              icon: Icon(Icons.close, color: Colors.grey[500]),
              onPressed: onClear,
              tooltip: '清除',
            ),
        ],
      ),
    );
  }

  Future<void> _pickAvatar({required bool isUser}) async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery, maxWidth: 256, maxHeight: 256);
    
    if (image == null) return;

    // Copy to app directory
    final appDir = await getApplicationDocumentsDirectory();
    final fileName = isUser ? 'user_avatar.jpg' : 'claude_avatar.jpg';
    final savedPath = '${appDir.path}/$fileName';
    
    await File(image.path).copy(savedPath);
    
    final storage = context.read<StorageService>();
    if (isUser) {
      await storage.saveUserAvatar(savedPath);
      setState(() => _userAvatarPath = savedPath);
    } else {
      await storage.saveClaudeAvatar(savedPath);
      setState(() => _claudeAvatarPath = savedPath);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('頭像已更新')),
      );
    }
  }
  
  Future<void> _pickBackgroundImage(ThemeNotifier themeNotifier) async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1920, maxHeight: 1920);
    
    if (image == null) return;

    // Copy to app directory
    final appDir = await getApplicationDocumentsDirectory();
    final fileName = 'chat_background_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final savedPath = '${appDir.path}/$fileName';
    
    await File(image.path).copy(savedPath);
    themeNotifier.setBackgroundPath(savedPath);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('背景已更新')),
      );
    }
  }

  Future<void> _clearAvatar({required bool isUser}) async {
    final storage = context.read<StorageService>();
    if (isUser) {
      await storage.saveUserAvatar(null);
      setState(() => _userAvatarPath = null);
    } else {
      await storage.saveClaudeAvatar(null);
      setState(() => _claudeAvatarPath = null);
    }
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildCard({required Widget child}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.05),
        ),
        boxShadow: !isDark ? [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            spreadRadius: 2,
          )
        ] : null,
      ),
      child: child,
    );
  }

  void _setAnthropicDefaults() {
    setState(() {
      _apiBaseUrlController.text = 'https://api.anthropic.com';
      _apiPathController.text = '/v1/messages';
      _modelNameController.text = 'claude-sonnet-4-20250514';
    });
  }

  void _setOpenRouterDefaults() {
    setState(() {
      _apiBaseUrlController.text = 'https://openrouter.ai/api';
      _apiPathController.text = '/v1/chat/completions';
      _modelNameController.text = 'anthropic/claude-sonnet-4';
    });
  }

  Future<void> _saveApiSettings() async {
    final storage = context.read<StorageService>();
    await storage.saveApiKey(_apiKeyController.text.trim());
    await storage.saveApiBaseUrl(_apiBaseUrlController.text.trim());
    await storage.saveApiPath(_apiPathController.text.trim());
    await storage.saveModelName(_modelNameController.text.trim());
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('API 設置已保存'),
          backgroundColor: Theme.of(context).colorScheme.primary,
        ),
      );
    }
  }

  Future<void> _saveSystemPrompt() async {
    final storage = context.read<StorageService>();
    await storage.saveSystemPrompt(_systemPromptController.text.trim());
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('系統提示詞已保存'),
          backgroundColor: Theme.of(context).colorScheme.secondary,
        ),
      );
    }
  }

  Future<void> _exportChat() async {
    final chatService = context.read<ChatService>();
    
    if (chatService.messages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('沒有聊天記錄可導出')),
      );
      return;
    }

    try {
      // 1. Get content
      final content = chatService.getSessionExportContent();
      final dateStr = DateTime.now().toString().split('.')[0].replaceAll(':', '-').replaceAll(' ', '_');
      final defaultName = 'claude_chat_$dateStr.txt';

      // 2. Pick location
      String? outputFile = await FilePicker.platform.saveFile(
        dialogTitle: '導出聊天記錄',
        fileName: defaultName,
        type: FileType.custom,
        allowedExtensions: ['txt'],
      );

      if (outputFile == null) {
        // User canceled
        return;
      }

      // 3. Write file
      final file = File(outputFile);
      await file.writeAsString(content);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('已保存到: $outputFile'),
            duration: const Duration(seconds: 3),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('導出失敗: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _importChat() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result == null || result.files.isEmpty) {
        return;
      }

      final filePath = result.files.first.path;
      if (filePath == null) {
        return;
      }

      final chatService = context.read<ChatService>();
      final success = await chatService.importFromFile(filePath);
      
      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('聊天記錄導入成功！'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('導入失敗，請檢查文件格式'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('導入錯誤: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
