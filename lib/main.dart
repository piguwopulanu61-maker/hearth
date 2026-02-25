import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'services/chat_service.dart';
import 'services/storage_service.dart';
import 'screens/chat_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/session_list_screen.dart';

// Official Claude palette
class ClaudeColors {
  static const primary = Color(0xFFDA7756);
  static const background = Color(0xFFF5F5F0);
  static const surface = Colors.white;
  static const onSurface = Color(0xFF1A1A1A);
  static const secondary = Color(0xFFEFEFE9);
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Hive.initFlutter();
  
  final storageService = StorageService();
  await storageService.init();
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ChatService(storageService)),
        Provider.value(value: storageService),
        ChangeNotifierProvider(create: (_) => ThemeNotifier(storageService)),
      ],
      child: const ClaudeChatApp(),
    ),
  );
}

class ThemeNotifier extends ChangeNotifier {
  final StorageService _storage;
  String? _backgroundPath;
  bool _hideUserProfile = false;
  bool _userMessageRightAlign = true;
  bool _showMemoryStatus = true;
  bool _aiBubbleLikeUser = false;

  ThemeNotifier(this._storage) {
    _backgroundPath = _storage.getBackgroundPath();
    _hideUserProfile = _storage.getHideUserProfile();
    _userMessageRightAlign = _storage.getUserMessageRightAlign();
    _showMemoryStatus = _storage.getShowMemoryStatus();
    _aiBubbleLikeUser = _storage.getAiBubbleLikeUser();
  }

  ThemeMode get themeMode => ThemeMode.light;
  String? get backgroundPath => _backgroundPath;
  bool get hideUserProfile => _hideUserProfile;
  bool get userMessageRightAlign => _userMessageRightAlign;
  bool get showMemoryStatus => _showMemoryStatus;
  bool get aiBubbleLikeUser => _aiBubbleLikeUser;

  void setBackgroundPath(String? path) {
    _backgroundPath = path;
    _storage.saveBackgroundPath(path);
    notifyListeners();
  }

  void setHideUserProfile(bool hide) {
    _hideUserProfile = hide;
    _storage.saveHideUserProfile(hide);
    notifyListeners();
  }

  void setUserMessageRightAlign(bool right) {
    _userMessageRightAlign = right;
    _storage.saveUserMessageRightAlign(right);
    notifyListeners();
  }

  void setShowMemoryStatus(bool show) {
    _showMemoryStatus = show;
    _storage.saveShowMemoryStatus(show);
    notifyListeners();
  }

  void setAiBubbleLikeUser(bool likeUser) {
    _aiBubbleLikeUser = likeUser;
    _storage.saveAiBubbleLikeUser(likeUser);
    notifyListeners();
  }
}

class ClaudeChatApp extends StatelessWidget {
  const ClaudeChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeNotifier>(
      builder: (context, themeNotifier, child) {
        final lightTheme = ThemeData.light().copyWith(
          colorScheme: const ColorScheme.light(
            primary: ClaudeColors.primary,
            secondary: ClaudeColors.secondary,
            surface: ClaudeColors.surface,
            onSurface: ClaudeColors.onSurface,
            background: ClaudeColors.background,
          ),
          scaffoldBackgroundColor: ClaudeColors.background,
          appBarTheme: const AppBarTheme(
            backgroundColor: ClaudeColors.background,
            elevation: 0,
            centerTitle: true,
            iconTheme: IconThemeData(color: ClaudeColors.onSurface),
            titleTextStyle: TextStyle(
              color: ClaudeColors.onSurface, 
              fontSize: 18, 
              fontWeight: FontWeight.w600,
              fontFamily: 'serif',
            ),
          ),
          cardTheme: CardTheme(
            color: ClaudeColors.surface,
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: ClaudeColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
               borderRadius: BorderRadius.circular(24),
               borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
               borderRadius: BorderRadius.circular(24),
               borderSide: const BorderSide(color: ClaudeColors.primary),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            hintStyle: TextStyle(color: Colors.grey[400]),
          ),
          floatingActionButtonTheme: const FloatingActionButtonThemeData(
            backgroundColor: ClaudeColors.primary,
            foregroundColor: Colors.white,
          ),
          sliderTheme: SliderThemeData(
            activeTrackColor: ClaudeColors.primary,
            thumbColor: ClaudeColors.primary,
            overlayColor: ClaudeColors.primary.withValues(alpha: 0.2),
          ),
        );

        return MaterialApp(
          title: 'Hearth',
          debugShowCheckedModeBanner: false,
          themeMode: ThemeMode.light,
          theme: lightTheme,
          home: const ChatScreen(),
          routes: {
            '/settings': (context) => const SettingsScreen(),
            '/sessions': (context) => const SessionListScreen(),
          },
        );
      },
    );
  }
}
