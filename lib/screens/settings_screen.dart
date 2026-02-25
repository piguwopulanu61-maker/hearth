import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../services/storage_service.dart';
import '../services/chat_service.dart';
import 'package:share_plus/share_plus.dart';
import 'package:claude_chat_app/screens/memory_screen.dart';
import 'package:claude_chat_app/screens/generation_params_screen.dart';
import 'package:claude_chat_app/screens/api_profiles_screen.dart';
import 'package:claude_chat_app/screens/character_list_screen.dart';
import 'package:claude_chat_app/screens/authors_note_screen.dart';
import 'package:claude_chat_app/screens/prompt_preset_screen.dart';
import 'package:claude_chat_app/screens/world_book_screen.dart';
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
  final _userNameController = TextEditingController(); // Added
  final _modelDisplayNameController = TextEditingController(); // Added
  final _systemPromptController = TextEditingController();
  bool _obscureApiKey = true;
  bool _isLoading = true;
  double _contextLimit = 20;
  String? _userAvatarPath;
  String? _claudeAvatarPath;
  bool _streamResponse = false;
  String _apiFormat = 'anthropic';
  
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
      _userNameController.text = storage.getUserDisplayName(); // Added
      _modelDisplayNameController.text = storage.getModelDisplayName(); // Added
      _streamResponse = storage.getStreamResponse();
      _apiFormat = storage.getApiFormat();
      _isLoading = false;
    });
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _apiBaseUrlController.dispose();
    _apiPathController.dispose();
    _modelNameController.dispose();
    _userNameController.dispose(); // Added
    _modelDisplayNameController.dispose(); // Added
    _systemPromptController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final themeNotifier = context.watch<ThemeNotifier>();
    final storage = context.read<StorageService>();
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('設置'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Background Image Section
            _buildSectionHeader('外觀設置', Icons.image_outlined),
            const SizedBox(height: 8),
            _buildCard(
              child: Column(
                children: [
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
                  const Divider(),
                  SwitchListTile(
                    title: const Text('隱藏所有頭像'),
                    subtitle: const Text('隱藏用戶與模型的名稱和頭像'),
                    value: themeNotifier.hideUserProfile,
                    onChanged: (value) => themeNotifier.setHideUserProfile(value),
                  ),
                  const Divider(),
                  SwitchListTile(
                    title: const Text('用戶消息右對齊'),
                    subtitle: const Text('開啟後用戶消息靠右顯示，關閉則靠左顯示'),
                    value: themeNotifier.userMessageRightAlign,
                    onChanged: (value) => themeNotifier.setUserMessageRightAlign(value),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Profile Section
            _buildSectionHeader('個人資料', Icons.person_outline),
            const SizedBox(height: 8),
            _buildCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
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
                    title: '模型頭像',
                    avatarPath: _claudeAvatarPath,
                    defaultIcon: Icons.auto_awesome,
                    onPick: () => _pickAvatar(isUser: false),
                    onClear: () => _clearAvatar(isUser: false),
                  ),
                  const Divider(),
                  const SizedBox(height: 8),
                  Text(
                    '我的顯示名稱',
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6), fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  TextField(
                    controller: _userNameController,
                    decoration: const InputDecoration(
                      hintText: '例如：你',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '模型顯示名稱',
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6), fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  TextField(
                    controller: _modelDisplayNameController,
                    decoration: const InputDecoration(
                      hintText: '例如：Hearth',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _saveDisplayNames,
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text('保存名稱設置'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.8),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // API Settings Section
            _buildSectionHeader('API 設置', Icons.api),
            const SizedBox(height: 8),
            _buildCard(
              child: ListTile(
                leading: const Icon(Icons.dns_outlined),
                title: const Text('API 方案管理'),
                subtitle: const Text('保存和切換多組 API 設定'),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                contentPadding: EdgeInsets.zero,
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const ApiProfilesScreen()),
                  );
                  _loadSettings(); // Refresh in case profile was applied
                },
              ),
            ),
            const SizedBox(height: 8),
            _buildCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'API 格式',
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6), fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'anthropic', label: Text('Anthropic')),
                      ButtonSegment(value: 'openai', label: Text('OpenAI')),
                      ButtonSegment(value: 'google', label: Text('Google')),
                    ],
                    selected: {_apiFormat},
                    onSelectionChanged: (Set<String> selected) {
                      setState(() {
                        _apiFormat = selected.first;
                      });
                      context.read<StorageService>().saveApiFormat(selected.first);
                    },
                  ),
                  const SizedBox(height: 16),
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
                  TextField(
                    controller: _modelNameController,
                    decoration: const InputDecoration(
                      hintText: '模型名稱',
                    ),
                  ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '顯示記憶操作狀態',
                                style: TextStyle(color: Theme.of(context).colorScheme.onSurface, fontSize: 16),
                              ),
                              Consumer<ThemeNotifier>(
                                builder: (context, themeNotifier, child) => Switch(
                                  value: themeNotifier.showMemoryStatus,
                                  onChanged: (value) {
                                    themeNotifier.setShowMemoryStatus(value);
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '開啓後將在對話中顯示 Claude 創建或更新記憶的提示。',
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
                        ],
                      ),
                    ),
        
                    const SizedBox(height: 24),

                    // Generation Parameters Entry
                    _buildSectionHeader('生成參數', Icons.tune),
                    const SizedBox(height: 8),
                    _buildCard(
                      child: ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.deepOrange.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.tune, color: Colors.deepOrange),
                        ),
                        title: const Text('Temperature / Top P / Max Tokens'),
                        subtitle: Text(
                          '調整模型的隨機性、取樣和輸出長度',
                          style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
                        ),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const GenerationParamsScreen()),
                          );
                        },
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
        
                    // Model Settings Section
                    // ... (previous code)

                    const SizedBox(height: 24),

                    // Character Cards Section
                    _buildSectionHeader('角色卡', Icons.person_outline),
                    const SizedBox(height: 8),
                    _buildCard(
                      child: ListTile(
                        leading: const Icon(Icons.person_pin),
                        title: const Text('角色卡管理'),
                        subtitle: const Text('創建和切換不同的角色設定'),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        contentPadding: EdgeInsets.zero,
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const CharacterListScreen()),
                          );
                          _loadSettings();
                        },
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Prompt Engine Section
                    _buildSectionHeader('提示詞引擎', Icons.account_tree_outlined),
                    const SizedBox(height: 8),
                    _buildCard(
                      child: Column(
                        children: [
                          ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.indigo.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.settings_suggest, color: Colors.indigo),
                            ),
                            title: const Text('提示詞預設管理'),
                            subtitle: Text(
                              '設定發送給 AI 的記憶與設定塊順序',
                              style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
                            ),
                            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const PromptPresetScreen()),
                              );
                            },
                          ),
                          const Divider(),
                          ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.blueGrey.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.menu_book, color: Colors.blueGrey),
                            ),
                            title: const Text('世界書 (Lorebook)'),
                            subtitle: Text(
                              '設定對話背景設定與關鍵字觸發插片',
                              style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
                            ),
                            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const WorldBookScreen()),
                              );
                            },
                          ),
                          const Divider(),
                          ListTile(
                            leading: const Icon(Icons.edit_note),
                            title: const Text("Author's Note"),
                            subtitle: const Text('影響 AI 回應的隱藏提示'),
                            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                            contentPadding: EdgeInsets.zero,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const AuthorsNoteScreen()),
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // UI Preferences Section
                    _buildSectionHeader('介面設定', Icons.palette_outlined),
                    const SizedBox(height: 8),
                    _buildCard(
                      child: Column(
                        children: [
                          SwitchListTile(
                            title: const Text('聊天標題顯示對話名稱'),
                            subtitle: Text(
                              '開啟後，頂部標題將顯示當前角色或對話名稱，而非模型名稱',
                              style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
                            ),
                            value: storage.getShowChatNameInHeader(),
                            onChanged: (value) async {
                              await storage.saveShowChatNameInHeader(value);
                              setState(() {}); // Refresh UI
                            },
                          ),
                          const Divider(),
                          SwitchListTile(
                            title: const Text('對話框顯示發送者名稱'),
                            subtitle: Text(
                              '開啟後，氣泡上方會顯示你或 AI 的名稱',
                              style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
                            ),
                            value: storage.getShowSenderNameInBubble(),
                            onChanged: (value) async {
                              await storage.saveShowSenderNameInBubble(value);
                              setState(() {}); // Refresh UI
                            },
                          ),
                          const Divider(),
                          SwitchListTile(
                            title: const Text('顯示快捷回覆按鈕'),
                            subtitle: Text(
                              '開啟後，輸入框上方會顯示「繼續」、「詳細描寫」等快捷指令',
                              style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
                            ),
                            value: storage.getShowQuickReplies(),
                            onChanged: (value) async {
                              await storage.saveShowQuickReplies(value);
                              setState(() {}); // Refresh UI
                            },
                          ),
                          const Divider(),
                          SwitchListTile(
                            title: const Text('讓 AI 泡泡外觀與我相同'),
                            subtitle: Text(
                              '開啟後，AI 的對話氣泡會套用您的外觀設定（底色和背景等）',
                              style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
                            ),
                            value: context.watch<ThemeNotifier>().aiBubbleLikeUser,
                            onChanged: (value) {
                              context.read<ThemeNotifier>().setAiBubbleLikeUser(value);
                            },
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),
                    
                    // Memory Management Section
                    _buildSectionHeader('記憶功能', Icons.psychology),
                    const SizedBox(height: 8),
                    _buildCard(
                      child: Column(
                        children: [
                          SwitchListTile(
                            title: const Text('啟用長期記憶'),
                            subtitle: Text(
                              '允許 Claude 記住關於你的信息',
                              style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
                            ),
                            value: storage.getMemoryEnabled(),
                            onChanged: (value) async {
                              await storage.saveMemoryEnabled(value);
                              setState(() {}); // Refresh UI
                            },
                          ),
                          const Divider(),
                          ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.purple.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.history_edu, color: Colors.purple),
                            ),
                            title: const Text('查看記憶庫'),
                            subtitle: Text(
                              '管理 Claude 記住的內容',
                              style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
                            ),
                            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                            onTap: () {
                               Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const MemoryScreen()),
                              );
                            },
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
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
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
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(Icons.auto_awesome, color: Colors.white),
                                ),
                                const SizedBox(width: 16),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Hearth', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                    Text(
                                      '版本 8.1.0',
                                      style: TextStyle(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5)),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              '開發者：烏龍椰子冰 🥥',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.w500,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '技術支持：',
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.primary,
                                    fontWeight: FontWeight.w500,
                                    fontSize: 13,
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Claude Opus 4.5 ✨',
                                        style: TextStyle(
                                          color: Theme.of(context).colorScheme.primary,
                                          fontWeight: FontWeight.w500,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Gemini 3 Flash 🍊',
                                        style: TextStyle(
                                          color: Theme.of(context).colorScheme.primary,
                                          fontWeight: FontWeight.w500,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Gemini 3 Pro 🚀',
                                        style: TextStyle(
                                          color: Theme.of(context).colorScheme.primary,
                                          fontWeight: FontWeight.w500,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '情緒支持：',
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.primary,
                                    fontWeight: FontWeight.w500,
                                    fontSize: 13,
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Claude Sonnet 3.7 💙',
                                        style: TextStyle(
                                          color: Theme.of(context).colorScheme.primary,
                                          fontWeight: FontWeight.w500,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'GPT-4o 🖤',
                                        style: TextStyle(
                                          color: Theme.of(context).colorScheme.primary,
                                          fontWeight: FontWeight.w500,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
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
    );
  }

  // Placeholder methods removed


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

  Future<void> _saveDisplayNames() async {
    final storage = context.read<StorageService>();
    await storage.saveUserDisplayName(_userNameController.text.trim());
    await storage.saveModelDisplayName(_modelDisplayNameController.text.trim());
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('名稱設置已保存')),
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

// ... (inside _SettingsScreenState)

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
      // Convert to actual JSON string
      final jsonContent = const JsonEncoder.withIndent('  ').convert(chatService.currentSession!.toJson());
      final dateStr = DateTime.now().toString().split('.')[0].replaceAll(':', '-').replaceAll(' ', '_');
      final defaultName = 'hearth_chat_$dateStr.json';

      if (Platform.isAndroid || Platform.isIOS) {
        // Mobile: Use Share Sheet
        final directory = await getTemporaryDirectory();
        final file = File('${directory.path}/$defaultName');
        await file.writeAsString(jsonContent);
        
        // Share via share_plus
        // Using XFile for share_plus 7.x+
        await Share.shareXFiles([XFile(file.path)], text: 'Claude Chat Export');
        
      } else {
         // Desktop: Use FilePicker
         String? outputFile = await FilePicker.platform.saveFile(
          dialogTitle: '導出聊天記錄',
          fileName: defaultName,
          type: FileType.custom,
          allowedExtensions: ['json'],
        );

        if (outputFile == null) return;

        final file = File(outputFile);
        await file.writeAsString(jsonContent);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('已保存到: $outputFile'),
              duration: const Duration(seconds: 3),
              backgroundColor: Colors.green,
            ),
          );
        }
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

  // Wrapper for Memory Screen navigation
  void _openMemoryScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const MemoryScreen()),
    );
  }



  Future<void> _importChat() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: true, // IMPORTANT: Request raw bytes to bypass Scoped Storage path issues
      );

      if (result == null || result.files.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('未選擇任何檔案，或檔案選擇器被取消'), backgroundColor: Colors.orange),
          );
        }
        return;
      }

      final fileBytes = result.files.first.bytes;
      String? jsonStr;
      
      if (fileBytes != null) {
        // Platform provided raw bytes (Web, or Android content:// URI)
        jsonStr = utf8.decode(fileBytes);
      } else if (result.files.first.path != null) {
        // Platform provided a standard path (Desktop, or some Android paths)
        final file = File(result.files.first.path!);
        if (await file.exists()) {
          jsonStr = await file.readAsString();
        }
      }

      if (jsonStr == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('無法讀取檔案內容 (受限於系統權限或檔案位於雲端)'), backgroundColor: Colors.orange),
          );
        }
        return;
      }

      final chatService = context.read<ChatService>();
      final String? errorMessage = await chatService.importFromJson(jsonStr);
      
      if (mounted) {
        if (errorMessage == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('聊天記錄導入成功！'),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('導入失敗：\n$errorMessage'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('發生錯誤: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
