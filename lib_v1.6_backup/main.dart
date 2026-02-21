import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'services/chat_service.dart';
import 'services/storage_service.dart';
import 'screens/chat_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/session_list_screen.dart';

// Theme color presets
class ThemeColors {
  static const List<Map<String, dynamic>> presets = [
    {'name': '經典橙', 'primary': Color(0xFFDA7756), 'secondary': Color(0xFF8B5CF6)},
    {'name': '海洋藍', 'primary': Color(0xFF3B82F6), 'secondary': Color(0xFF06B6D4)},
    {'name': '森林綠', 'primary': Color(0xFF10B981), 'secondary': Color(0xFF84CC16)},
    {'name': '薰衣紫', 'primary': Color(0xFF8B5CF6), 'secondary': Color(0xFFEC4899)},
    {'name': '玫瑰粉', 'primary': Color(0xFFEC4899), 'secondary': Color(0xFFF472B6)},
    {'name': '夕陽橘', 'primary': Color(0xFFF97316), 'secondary': Color(0xFFEAB308)},
    {'name': '櫻花紅', 'primary': Color(0xFFEF4444), 'secondary': Color(0xFFF87171)},
    {'name': '星空黑', 'primary': Color(0xFF6B7280), 'secondary': Color(0xFF9CA3AF)},
  ];
  
  static Color getPrimary(int index) {
    if (index < 0 || index >= presets.length) return presets[0]['primary'] as Color;
    return presets[index]['primary'] as Color;
  }
  
  static Color getSecondary(int index) {
    if (index < 0 || index >= presets.length) return presets[0]['secondary'] as Color;
    return presets[index]['secondary'] as Color;
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Hive
  await Hive.initFlutter();
  
  // Initialize storage service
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
  int _colorIndex = 0;
  int _themeMode = 2; // 0: System, 1: Light, 2: Dark
  String? _backgroundPath;

  ThemeNotifier(this._storage) {
    _colorIndex = _storage.getThemeColor();
    _themeMode = _storage.getThemeMode();
    _backgroundPath = _storage.getBackgroundPath();
  }

  int get colorIndex => _colorIndex;
  ThemeMode get themeMode {
    switch (_themeMode) {
      case 0: return ThemeMode.system;
      case 1: return ThemeMode.light;
      case 2: return ThemeMode.dark;
      default: return ThemeMode.dark;
    }
  }
  String? get backgroundPath => _backgroundPath;

  void setColorIndex(int index) {
    _colorIndex = index;
    _storage.saveThemeColor(index);
    notifyListeners();
  }

  void setThemeMode(int mode) {
    _themeMode = mode;
    _storage.saveThemeMode(mode);
    notifyListeners();
  }

  void setBackgroundPath(String? path) {
    _backgroundPath = path;
    _storage.saveBackgroundPath(path);
    notifyListeners();
  }
}

class ClaudeChatApp extends StatelessWidget {
  const ClaudeChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeNotifier>(
      builder: (context, themeNotifier, child) {
        final primary = ThemeColors.getPrimary(themeNotifier.colorIndex);
        final secondary = ThemeColors.getSecondary(themeNotifier.colorIndex);
        
        // Define base themes
        final darkTheme = ThemeData.dark().copyWith(
          colorScheme: ColorScheme.dark(
            primary: primary,
            secondary: secondary,
            surface: const Color(0xFF1A1A2E), // Dark surface
            onSurface: Colors.white,
          ),
          scaffoldBackgroundColor: const Color(0xFF0F0F1A), // Dark background
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFF1A1A2E),
            elevation: 0,
            iconTheme: IconThemeData(color: Colors.white),
            titleTextStyle: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
          ),
          cardTheme: CardTheme(
            color: const Color(0xFF1A1A2E),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: const Color(0xFF252542),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            hintStyle: TextStyle(color: Colors.grey[500]),
          ),
          floatingActionButtonTheme: FloatingActionButtonThemeData(
            backgroundColor: primary,
            foregroundColor: Colors.white,
          ),
          sliderTheme: SliderThemeData(
            activeTrackColor: primary,
            thumbColor: primary,
            overlayColor: primary.withValues(alpha: 0.2),
          ),
        );

        final lightTheme = ThemeData.light().copyWith(
          colorScheme: ColorScheme.light(
            primary: primary,
            secondary: secondary,
            surface: const Color(0xFFFFFFFF),
            onSurface: Colors.black,
            background: const Color(0xFFF3F4F6),
          ),
          scaffoldBackgroundColor: const Color(0xFFF3F4F6),
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.white,
            elevation: 0,
            iconTheme: IconThemeData(color: Colors.black87),
            titleTextStyle: TextStyle(color: Colors.black87, fontSize: 20, fontWeight: FontWeight.bold),
          ),
          cardTheme: CardTheme(
            color: Colors.white,
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: BorderSide.none,
              gapPadding: 0,
            ),
            enabledBorder: OutlineInputBorder(
               borderRadius: BorderRadius.circular(24),
               borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
               borderRadius: BorderRadius.circular(24),
               borderSide: BorderSide(color: primary),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            hintStyle: TextStyle(color: Colors.grey[400]),
          ),
          floatingActionButtonTheme: FloatingActionButtonThemeData(
            backgroundColor: primary,
            foregroundColor: Colors.white,
          ),
          sliderTheme: SliderThemeData(
            activeTrackColor: primary,
            thumbColor: primary,
            overlayColor: primary.withValues(alpha: 0.2),
          ),
        );

        return MaterialApp(
          title: 'Claude Chat',
          debugShowCheckedModeBanner: false,
          themeMode: themeNotifier.themeMode,
          theme: lightTheme,
          darkTheme: darkTheme,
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
