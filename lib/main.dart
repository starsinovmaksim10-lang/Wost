import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef JsonMap = Map<String, dynamic>;
typedef JsonList = List<JsonMap>;
typedef StringList = List<String>;
typedef StringMap = Map<String, String>;

const String kSupabaseUrl = 'https://alqrlbtyrnldjfyjxbxn.supabase.co';
const String kSupabaseKey = 'sb_publishable_gE-skOXHu_u7qzx8bpkO2g_4JwvhPih';

SupabaseClient get supabase => Supabase.instance.client;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: kSupabaseUrl,
    anonKey: kSupabaseKey,
  );
  final settings = WostSettings();
  await settings.load();
  runApp(WostRoot(settings: settings));
}

// ==========================================
// ПЛАВНЫЕ ПЕРЕХОДЫ МЕЖДУ ВСЕМИ ЭКРАНАМИ
// ==========================================

class WostPageRoute<T> extends PageRouteBuilder<T> {
  WostPageRoute({required Widget page})
      : super(
          transitionDuration: const Duration(milliseconds: 320),
          reverseTransitionDuration: const Duration(milliseconds: 260),
          pageBuilder: (_, __, ___) => page,
          transitionsBuilder: (_, animation, __, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.06, 0.0),
                  end: Offset.zero,
                ).animate(curved),
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.97, end: 1.0).animate(curved),
                  child: child,
                ),
              ),
            );
          },
        );
}

// ==========================================
// МОДЕЛИ ДАННЫХ
// ==========================================

enum WostThemeType { darkBlue, dark, amoled, light }

enum WostFolderKind { all, personal, groups, channels, custom }

class WostFolder {
  final String id;
  final String name;
  final WostFolderKind kind;
  final StringList chatIds;

  WostFolder({
    required this.id,
    required this.name,
    required this.kind,
    StringList? chatIds,
  }) : chatIds = chatIds ?? <String>[];

  JsonMap toMap() => {
        'id': id,
        'name': name,
        'kind': kind.index,
        'chatIds': chatIds,
      };

  factory WostFolder.fromMap(JsonMap map) {
    final kIdx = (map['kind'] ?? 0) as int;
    final rawIds = (map['chatIds'] as List?) ?? [];
    return WostFolder(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? 'Папка').toString(),
      kind: WostFolderKind
          .values[kIdx.clamp(0, WostFolderKind.values.length - 1)],
      chatIds: rawIds.map((e) => e.toString()).toList(),
    );
  }
}

class WostProfile {
  final String id;
  final String email;
  final String username;
  final String displayName;
  final String bio;
  final String? avatarUrl;
  final DateTime? lastSeen;

  WostProfile({
    required this.id,
    required this.email,
    required this.username,
    required this.displayName,
    required this.bio,
    this.avatarUrl,
    this.lastSeen,
  });

  factory WostProfile.fromMap(JsonMap map) {
    return WostProfile(
      id: map['id'] as String,
      email: (map['email'] ?? '') as String,
      username: (map['username'] ?? 'user') as String,
      displayName: (map['display_name'] ?? 'Пользователь') as String,
      bio: (map['bio'] ?? '') as String,
      avatarUrl: map['avatar_url'] as String?,
      lastSeen: map['last_seen'] != null
          ? DateTime.tryParse(map['last_seen'].toString())?.toLocal()
          : null,
    );
  }

  String get avatarLetter => displayName.trim().isNotEmpty
      ? displayName.trim().characters.first.toUpperCase()
      : '?';

  bool get isOnline {
    if (lastSeen == null) return false;
    return DateTime.now().difference(lastSeen!).inMinutes < 2;
  }

  String get statusText {
    if (isOnline) return 'в сети';
    if (lastSeen == null) return 'был(а) недавно';
    final now = DateTime.now();
    final t =
        '${lastSeen!.hour.toString().padLeft(2, '0')}:${lastSeen!.minute.toString().padLeft(2, '0')}';
    if (lastSeen!.year == now.year &&
        lastSeen!.month == now.month &&
        lastSeen!.day == now.day) {
      return 'был(а) сегодня в $t';
    }
    return 'был(а) ${lastSeen!.day.toString().padLeft(2, '0')}.${lastSeen!.month.toString().padLeft(2, '0')} в $t';
  }
}

class WostChatSummary {
  final String id;
  final bool isGroup;
  final bool isChannel;
  final bool isSaved;
  final String title;
  final String? avatarUrl;
  final WostProfile? otherUser;
  final String lastMessage;
  final DateTime? lastMessageAt;
  final int unreadCount;

  WostChatSummary({
    required this.id,
    required this.isGroup,
    required this.isChannel,
    required this.isSaved,
    required this.title,
    this.avatarUrl,
    this.otherUser,
    required this.lastMessage,
    this.lastMessageAt,
    this.unreadCount = 0,
  });

  String resolvedTitle(WostSettings settings) {
    if (isSaved) return 'Избранное';
    if (isGroup || isChannel) return title.isEmpty ? 'Чат' : title;
    if (otherUser != null) return settings.resolveProfileName(otherUser!);
    return 'Пользователь';
  }

  String? get resolvedAvatarUrl {
    if (isSaved) return null;
    if (isGroup || isChannel) return avatarUrl;
    return otherUser?.avatarUrl;
  }

  String avatarLetter(WostSettings settings) {
    if (isSaved) return '★';
    final t = resolvedTitle(settings).trim();
    return t.isNotEmpty ? t.characters.first.toUpperCase() : 'W';
  }

  String get formattedTime {
    if (lastMessageAt == null) return '';
    final dt = lastMessageAt!.toLocal();
    final now = DateTime.now();
    if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    }
    return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}';
  }

  List<Color> get avatarGradient {
    if (isSaved) return const [Color(0xFF3390EC), Color(0xFF1D4ED8)];
    final palettes = [
      const [Color(0xFF6366F1), Color(0xFF3B82F6)],
      const [Color(0xFFEC4899), Color(0xFFF43F5E)],
      const [Color(0xFF10B981), Color(0xFF059669)],
      const [Color(0xFFF59E0B), Color(0xFFD97706)],
      const [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
      const [Color(0xFF06B6D4), Color(0xFF0284C7)],
    ];
    return palettes[id.hashCode.abs() % palettes.length];
  }
}

class WostMessage {
  final String id;
  final String chatId;
  final String senderId;
  final String msgType;
  final String content;
  final String? mediaUrl;
  final String? replyToId;
  final bool isRead;
  final DateTime createdAt;

  WostMessage({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.msgType,
    required this.content,
    this.mediaUrl,
    this.replyToId,
    required this.isRead,
    required this.createdAt,
  });

  factory WostMessage.fromMap(JsonMap map) {
    return WostMessage(
      id: map['id'] as String,
      chatId: map['chat_id'] as String,
      senderId: map['sender_id'] as String,
      msgType: (map['msg_type'] ?? 'text') as String,
      content: (map['content'] ?? '') as String,
      mediaUrl: map['media_url'] as String?,
      replyToId: map['reply_to_id'] as String?,
      isRead: (map['is_read'] ?? false) as bool,
      createdAt: DateTime.tryParse(map['created_at'].toString())?.toLocal() ??
          DateTime.now(),
    );
  }

  String get timeText =>
      '${createdAt.hour.toString().padLeft(2, '0')}:${createdAt.minute.toString().padLeft(2, '0')}';
}

// ==========================================
// УНИВЕРСАЛЬНЫЙ КРУГЛЫЙ АВАТАР (ФОТО ИЛИ БУКВА)
// ==========================================

class WostAvatar extends StatelessWidget {
  final String? imageUrl;
  final String letter;
  final double size;
  final List<Color> gradient;
  final bool showOnline;
  final Color borderBgColor;

  const WostAvatar({
    super.key,
    required this.imageUrl,
    required this.letter,
    required this.size,
    required this.gradient,
    this.showOnline = false,
    this.borderBgColor = Colors.black,
  });

  @override
  Widget build(BuildContext context) {
    final hasImg = imageUrl != null && imageUrl!.trim().isNotEmpty;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradient,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          alignment: Alignment.center,
          child: hasImg
              ? Image.network(
                  imageUrl!,
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _letterText(),
                )
              : _letterText(),
        ),
        if (showOnline)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: size * 0.28,
              height: size * 0.28,
              decoration: BoxDecoration(
                color: const Color(0xFF22C55E),
                shape: BoxShape.circle,
                border: Border.all(color: borderBgColor, width: 2),
              ),
            ),
          ),
      ],
    );
  }

  Widget _letterText() {
    return Text(
      letter,
      style: TextStyle(
        color: Colors.white,
        fontSize: size * 0.42,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}

// ==========================================
// НАСТРОЙКИ, ПАПКИ И КОНТАКТЫ (СОХРАНЕНИЕ НА УСТРОЙСТВЕ)
// ==========================================

class WostSettings extends ChangeNotifier {
  WostThemeType themeType = WostThemeType.darkBlue;
  int accentIndex = 0;
  double fontSize = 15.0;
  double bubbleRadius = 18.0;
  int wallpaperIndex = 0;

  bool notificationsEnabled = true;
  bool soundEnabled = true;
  bool vibrationEnabled = true;
  bool showMessagePreview = true;
  bool groupNotifications = true;

  String lastSeenPrivacy = 'Все';
  String emailPrivacy = 'Никто';
  bool twoFactorEnabled = false;
  String? passcode;
  bool isAppLocked = false;

  bool autoDownloadWifi = true;
  bool autoDownloadMobile = false;
  bool dataSaver = false;
  double cacheSizeMb = 12.4;

  // Настраиваемые папки чатов (можно убирать все — зона исчезнет)
  List<WostFolder> folders = [];

  // Сохранённые контакты и кастомные имена («как ты его записал»)
  StringList savedContactIds = [];
  StringMap contactAliases = {};

  final List<Color> accentPalette = const [
    Color(0xFF3390EC),
    Color(0xFF8B5CF6),
    Color(0xFF10B981),
    Color(0xFFEC4899),
    Color(0xFFF59E0B),
    Color(0xFFEF4444),
  ];

  final List<String> wallpaperNames = const [
    'Стандарт',
    'Глубокий космос',
    'Северное сияние',
    'Ночной закат',
    'Неон',
  ];

  Color get accentColor => accentPalette[accentIndex % accentPalette.length];

  List<WostFolder> _defaultFolders() => [
        WostFolder(id: 'f_all', name: 'Все', kind: WostFolderKind.all),
        WostFolder(
            id: 'f_personal', name: 'Личные', kind: WostFolderKind.personal),
        WostFolder(
            id: 'f_channels', name: 'Каналы', kind: WostFolderKind.channels),
      ];

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final tIdx = prefs.getInt('themeType') ?? 0;
    themeType =
        WostThemeType.values[tIdx.clamp(0, WostThemeType.values.length - 1)];
    accentIndex = prefs.getInt('accentIndex') ?? 0;
    fontSize = prefs.getDouble('fontSize') ?? 15.0;
    bubbleRadius = prefs.getDouble('bubbleRadius') ?? 18.0;
    wallpaperIndex = prefs.getInt('wallpaperIndex') ?? 0;

    notificationsEnabled = prefs.getBool('notificationsEnabled') ?? true;
    soundEnabled = prefs.getBool('soundEnabled') ?? true;
    vibrationEnabled = prefs.getBool('vibrationEnabled') ?? true;
    showMessagePreview = prefs.getBool('showMessagePreview') ?? true;
    groupNotifications = prefs.getBool('groupNotifications') ?? true;

    lastSeenPrivacy = prefs.getString('lastSeenPrivacy') ?? 'Все';
    emailPrivacy = prefs.getString('emailPrivacy') ?? 'Никто';
    twoFactorEnabled = prefs.getBool('twoFactorEnabled') ?? false;
    passcode = prefs.getString('passcode');
    if (passcode != null && passcode!.isNotEmpty) {
      isAppLocked = true;
    }

    autoDownloadWifi = prefs.getBool('autoDownloadWifi') ?? true;
    autoDownloadMobile = prefs.getBool('autoDownloadMobile') ?? false;
    dataSaver = prefs.getBool('dataSaver') ?? false;

    final rawFolders = prefs.getString('wost_folders_v3');
    if (rawFolders == null) {
      folders = _defaultFolders();
    } else {
      try {
        final decoded = jsonDecode(rawFolders) as List;
        folders = decoded
            .map((e) => WostFolder.fromMap(e as JsonMap))
            .toList();
      } catch (_) {
        folders = _defaultFolders();
      }
    }

    savedContactIds = prefs.getStringList('wost_saved_contacts') ?? [];
    final rawAliases = prefs.getString('wost_contact_aliases');
    if (rawAliases != null) {
      try {
        final decoded = jsonDecode(rawAliases) as JsonMap;
        contactAliases = decoded.map((k, v) => MapEntry(k, v.toString()));
      } catch (_) {
        contactAliases = {};
      }
    }

    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('themeType', themeType.index);
    await prefs.setInt('accentIndex', accentIndex);
    await prefs.setDouble('fontSize', fontSize);
    await prefs.setDouble('bubbleRadius', bubbleRadius);
    await prefs.setInt('wallpaperIndex', wallpaperIndex);

    await prefs.setBool('notificationsEnabled', notificationsEnabled);
    await prefs.setBool('soundEnabled', soundEnabled);
    await prefs.setBool('vibrationEnabled', vibrationEnabled);
    await prefs.setBool('showMessagePreview', showMessagePreview);
    await prefs.setBool('groupNotifications', groupNotifications);

    await prefs.setString('lastSeenPrivacy', lastSeenPrivacy);
    await prefs.setString('emailPrivacy', emailPrivacy);
    await prefs.setBool('twoFactorEnabled', twoFactorEnabled);
    if (passcode == null || passcode!.isEmpty) {
      await prefs.remove('passcode');
    } else {
      await prefs.setString('passcode', passcode!);
    }

    await prefs.setBool('autoDownloadWifi', autoDownloadWifi);
    await prefs.setBool('autoDownloadMobile', autoDownloadMobile);
    await prefs.setBool('dataSaver', dataSaver);

    await prefs.setString(
      'wost_folders_v3',
      jsonEncode(folders.map((f) => f.toMap()).toList()),
    );
    await prefs.setStringList('wost_saved_contacts', savedContactIds);
    await prefs.setString('wost_contact_aliases', jsonEncode(contactAliases));
  }

  void updateAndSave(VoidCallback action) {
    action();
    notifyListeners();
    _save();
  }

  // Управление папками
  void addFolder(String name, WostFolderKind kind, {StringList? chatIds}) {
    final clean = name.trim();
    if (clean.isEmpty) return;
    updateAndSave(() {
      folders.add(
        WostFolder(
          id: 'f_${DateTime.now().millisecondsSinceEpoch}',
          name: clean,
          kind: kind,
          chatIds: chatIds,
        ),
      );
    });
  }

  void removeFolder(String folderId) {
    updateAndSave(() {
      folders.removeWhere((f) => f.id == folderId);
    });
  }

  void toggleChatInFolder(String folderId, String chatId) {
    updateAndSave(() {
      final idx = folders.indexWhere((f) => f.id == folderId);
      if (idx == -1) return;
      final f = folders[idx];
      final updated = List<String>.from(f.chatIds);
      if (updated.contains(chatId)) {
        updated.remove(chatId);
      } else {
        updated.add(chatId);
      }
      folders[idx] = WostFolder(
        id: f.id,
        name: f.name,
        kind: f.kind,
        chatIds: updated,
      );
    });
  }

  // Управление контактами и кастомными именами
  String resolveProfileName(WostProfile profile) {
    final alias = contactAliases[profile.id];
    if (alias != null && alias.trim().isNotEmpty) return alias.trim();
    return profile.displayName;
  }

  void saveContact(String userId, {String? customName}) {
    updateAndSave(() {
      if (!savedContactIds.contains(userId)) {
        savedContactIds.add(userId);
      }
      if (customName != null) {
        final clean = customName.trim();
        if (clean.isEmpty) {
          contactAliases.remove(userId);
        } else {
          contactAliases[userId] = clean;
        }
      }
    });
  }

  void removeContact(String userId) {
    updateAndSave(() {
      savedContactIds.remove(userId);
      contactAliases.remove(userId);
    });
  }

  void lockApp() {
    if (passcode != null && passcode!.isNotEmpty) {
      isAppLocked = true;
      notifyListeners();
    }
  }

  bool unlockApp(String attempt) {
    if (attempt == passcode) {
      isAppLocked = false;
      notifyListeners();
      return true;
    }
    return false;
  }

  bool get isLight => themeType == WostThemeType.light;

  Color get bgColor {
    switch (themeType) {
      case WostThemeType.darkBlue:
        return const Color(0xFF131C26);
      case WostThemeType.dark:
        return const Color(0xFF141417);
      case WostThemeType.amoled:
        return const Color(0xFF000000);
      case WostThemeType.light:
        return const Color(0xFFF5F7FA);
    }
  }

  Color get appBarColor {
    switch (themeType) {
      case WostThemeType.darkBlue:
        return const Color(0xFF1D2836);
      case WostThemeType.dark:
        return const Color(0xFF202024);
      case WostThemeType.amoled:
        return const Color(0xFF0E0E10);
      case WostThemeType.light:
        return accentColor;
    }
  }

  Color get surfaceColor {
    switch (themeType) {
      case WostThemeType.darkBlue:
        return const Color(0xFF1D2937);
      case WostThemeType.dark:
        return const Color(0xFF222227);
      case WostThemeType.amoled:
        return const Color(0xFF141418);
      case WostThemeType.light:
        return const Color(0xFFFFFFFF);
    }
  }

  Color get chatBgColor {
    switch (themeType) {
      case WostThemeType.darkBlue:
        return const Color(0xFF0E1621);
      case WostThemeType.dark:
        return const Color(0xFF121214);
      case WostThemeType.amoled:
        return const Color(0xFF000000);
      case WostThemeType.light:
        return const Color(0xFFE5EDF5);
    }
  }

  Color get incomingBubbleColor {
    switch (themeType) {
      case WostThemeType.darkBlue:
        return const Color(0xFF182533);
      case WostThemeType.dark:
        return const Color(0xFF27272A);
      case WostThemeType.amoled:
        return const Color(0xFF18181B);
      case WostThemeType.light:
        return const Color(0xFFFFFFFF);
    }
  }

  Color get textColor =>
      isLight ? const Color(0xFF111827) : const Color(0xFFF3F4F6);

  Color get subTextColor =>
      isLight ? const Color(0xFF6B7280) : const Color(0xFF8B9BB0);

  Color get dividerColor =>
      isLight ? const Color(0xFFE2E8F0) : const Color(0xFF2A3848);

  BoxDecoration getChatBackgroundDecoration() {
    switch (wallpaperIndex) {
      case 1:
        return const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0F172A), Color(0xFF1E1B4B), Color(0xFF090D16)],
          ),
        );
      case 2:
        return const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF064E3B), Color(0xFF0F172A), Color(0xFF1E3A8A)],
          ),
        );
      case 3:
        return const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF4C1D95), Color(0xFF831843), Color(0xFF1F2937)],
          ),
        );
      case 4:
        return BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accentColor.withAlpha(70),
              chatBgColor,
              accentColor.withAlpha(40),
            ],
          ),
        );
      default:
        return BoxDecoration(color: chatBgColor);
    }
  }
}

// ==========================================
// КОРЕНЬ ПРИЛОЖЕНИЯ И ШЛЮЗ АВТОРИЗАЦИИ
// ==========================================

class WostRoot extends StatelessWidget {
  final WostSettings settings;
  const WostRoot({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        final brightness =
            settings.isLight ? Brightness.light : Brightness.dark;
        return MaterialApp(
          title: 'Wost',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            brightness: brightness,
            scaffoldBackgroundColor: settings.bgColor,
            colorScheme: ColorScheme.fromSeed(
              seedColor: settings.accentColor,
              brightness: brightness,
            ).copyWith(primary: settings.accentColor),
            appBarTheme: AppBarTheme(
              backgroundColor: settings.appBarColor,
              foregroundColor: Colors.white,
              elevation: 0,
            ),
          ),
          home: settings.isAppLocked
              ? PasscodeLockScreen(settings: settings)
              : AuthGate(settings: settings),
        );
      },
    );
  }
}

class AuthGate extends StatelessWidget {
  final WostSettings settings;
  const AuthGate({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: supabase.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = snapshot.data?.session ?? supabase.auth.currentSession;
        if (session == null) {
          return AuthScreen(settings: settings);
        }
        return HomeScreen(settings: settings);
      },
    );
  }
}

// ==========================================
// ЭКРАН ВХОДА И РЕГИСТРАЦИИ ПО ПОЧТЕ
// ==========================================

class AuthScreen extends StatefulWidget {
  final WostSettings settings;
  const AuthScreen({super.key, required this.settings});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool isRegister = true;
  bool loading = false;
  bool checkingUsername = false;
  bool? usernameAvailable;
  String? errorMessage;

  final _nameCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  String _cleanUsername(String raw) =>
      raw.trim().replaceAll('@', '').toLowerCase();

  bool _isValidUsername(String uname) =>
      RegExp(r'^[a-z0-9_]{3,24}$').hasMatch(uname);

  void _onUsernameChanged(String val) {
    _debounce?.cancel();
    final clean = _cleanUsername(val);
    if (!_isValidUsername(clean)) {
      setState(() {
        usernameAvailable = null;
        checkingUsername = false;
      });
      return;
    }
    setState(() => checkingUsername = true);
    _debounce = Timer(const Duration(milliseconds: 450), () async {
      try {
        final res = await supabase.rpc(
          'is_username_available',
          params: {'uname': clean},
        );
        if (!mounted) return;
        setState(() {
          usernameAvailable = res == true;
          checkingUsername = false;
        });
      } catch (_) {
        if (!mounted) return;
        setState(() => checkingUsername = false);
      }
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      errorMessage = null;
      loading = true;
    });

    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text.trim();

    try {
      if (!email.contains('@') || !email.contains('.')) {
        throw 'Введи корректный адрес электронной почты';
      }
      if (password.length < 6) {
        throw 'Пароль должен быть не короче 6 символов';
      }

      if (isRegister) {
        final name = _nameCtrl.text.trim();
        final uname = _cleanUsername(_usernameCtrl.text);

        if (name.length < 2) {
          throw 'Введи имя (минимум 2 символа)';
        }
        if (!_isValidUsername(uname)) {
          throw 'Юзернейм: от 3 до 24 символов, только английские буквы, цифры и _';
        }

        final isFree = await supabase.rpc(
          'is_username_available',
          params: {'uname': uname},
        );
        if (isFree != true) {
          throw 'Юзернейм @$uname уже занят! Выбери другой.';
        }

        final authRes = await supabase.auth.signUp(
          email: email,
          password: password,
          data: {'username': uname, 'display_name': name},
        );

        final user = authRes.user;
        if (user == null) {
          throw 'Не удалось создать аккаунт. Попробуй ещё раз.';
        }

        if (authRes.session == null) {
          throw 'На сервере включено подтверждение почты. Проверь почту или отключи Confirm email в Supabase.';
        }

        await supabase.from('profiles').upsert({
          'id': user.id,
          'email': email,
          'username': uname,
          'display_name': name,
          'bio': 'Новый пользователь Wost',
        });

        final savedChat = await supabase
            .from('chats')
            .insert({
              'is_group': false,
              'is_channel': false,
              'title': 'Избранное',
            })
            .select()
            .single();

        await supabase.from('chat_members').insert({
          'chat_id': savedChat['id'],
          'user_id': user.id,
          'role': 'owner',
        });

        await supabase.from('messages').insert({
          'chat_id': savedChat['id'],
          'sender_id': user.id,
          'content':
              'Добро пожаловать в Wost, $name! Это твоё облачное Избранное.',
        });
      } else {
        await supabase.auth.signInWithPassword(
          email: email,
          password: password,
        );
      }
    } on AuthException catch (e) {
      setState(() => errorMessage = _translateAuthError(e.message));
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        setState(
            () => errorMessage = 'Этот юзернейм уже занят! Попробуй другой.');
      } else {
        setState(() => errorMessage = 'Ошибка базы: ${e.message}');
      }
    } catch (e) {
      setState(() => errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String _translateAuthError(String msg) {
    final low = msg.toLowerCase();
    if (low.contains('invalid login')) return 'Неверная почта или пароль';
    if (low.contains('already registered')) {
      return 'Эта почта уже зарегистрирована — перейди во «Вход»';
    }
    if (low.contains('email not confirmed')) return 'Почта не подтверждена';
    if (low.contains('rate limit')) {
      return 'Слишком много попыток, подожди минуту';
    }
    return msg;
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    return Scaffold(
      backgroundColor: s.bgColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 82,
                    height: 82,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [s.accentColor, const Color(0xFF6366F1)],
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'W',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 42,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  isRegister ? 'Создать аккаунт Wost' : 'Вход в Wost',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: s.textColor,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isRegister
                      ? 'Твой уникальный @юзернейм закрепится навсегда'
                      : 'Войди по почте и паролю',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: s.subTextColor, fontSize: 14),
                ),
                const SizedBox(height: 26),
                if (isRegister) ...[
                  _inputField(
                    s,
                    controller: _nameCtrl,
                    label: 'Имя',
                    icon: Icons.person_outline_rounded,
                  ),
                  const SizedBox(height: 12),
                  _inputField(
                    s,
                    controller: _usernameCtrl,
                    label: 'Юзернейм (например, max_wost)',
                    icon: Icons.alternate_email_rounded,
                    onChanged: _onUsernameChanged,
                    suffix: checkingUsername
                        ? const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : usernameAvailable == true
                            ? const Icon(Icons.check_circle_rounded,
                                color: Colors.green)
                            : usernameAvailable == false
                                ? const Icon(Icons.cancel_rounded,
                                    color: Colors.redAccent)
                                : null,
                  ),
                  if (usernameAvailable == false)
                    const Padding(
                      padding: EdgeInsets.only(top: 6, left: 6),
                      child: Text(
                        'Этот юзернейм уже занят',
                        style: TextStyle(color: Colors.redAccent, fontSize: 12),
                      ),
                    )
                  else if (usernameAvailable == true)
                    const Padding(
                      padding: EdgeInsets.only(top: 6, left: 6),
                      child: Text(
                        'Юзернейм свободен!',
                        style: TextStyle(color: Colors.green, fontSize: 12),
                      ),
                    ),
                  const SizedBox(height: 12),
                ],
                _inputField(
                  s,
                  controller: _emailCtrl,
                  label: 'Электронная почта',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 12),
                _inputField(
                  s,
                  controller: _passwordCtrl,
                  label: 'Пароль (от 6 символов)',
                  icon: Icons.lock_outline_rounded,
                  obscure: true,
                ),
                if (errorMessage != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withAlpha(35),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      errorMessage!,
                      style: const TextStyle(
                          color: Colors.redAccent, fontSize: 13),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  height: 52,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: s.accentColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: loading ? null : _submit,
                    child: loading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            isRegister ? 'Зарегистрироваться' : 'Войти',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 14),
                TextButton(
                  onPressed: () {
                    setState(() {
                      isRegister = !isRegister;
                      errorMessage = null;
                    });
                  },
                  child: Text(
                    isRegister
                        ? 'Уже есть аккаунт? Войти'
                        : 'Нет аккаунта? Зарегистрироваться',
                    style: TextStyle(color: s.accentColor),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _inputField(
    WostSettings s, {
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscure = false,
    TextInputType? keyboardType,
    ValueChanged<String>? onChanged,
    Widget? suffix,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      onChanged: onChanged,
      style: TextStyle(color: s.textColor),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: s.subTextColor),
        prefixIcon: Icon(icon, color: s.subTextColor),
        suffixIcon: suffix,
        filled: true,
        fillColor: s.surfaceColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

// ==========================================
// ГЛАВНЫЙ ЭКРАН ПО ЭСКИЗУ WOST v0.3
// ==========================================

class HomeScreen extends StatefulWidget {
  final WostSettings settings;
  const HomeScreen({super.key, required this.settings});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  WostProfile? myProfile;
  List<WostChatSummary> chats = [];
  List<WostProfile> contactProfiles = [];
  bool loading = true;

  // 0 = Контакты (слева), 1 = Чаты (справа, открыто по умолчанию)
  int currentTab = 1;
  late final PageController _pageCtrl;

  String? selectedFolderId;
  RealtimeChannel? _realtimeChannel;
  Timer? _heartbeatTimer;

  String get _myId => supabase.auth.currentUser!.id;

  @override
  void initState() {
    super.initState();
    _pageCtrl = PageController(initialPage: 1);
    if (widget.settings.folders.isNotEmpty) {
      selectedFolderId = widget.settings.folders.first.id;
    }
    _initHome();
  }

  @override
  void dispose() {
    _heartbeatTimer?.cancel();
    _pageCtrl.dispose();
    if (_realtimeChannel != null) {
      supabase.removeChannel(_realtimeChannel!);
    }
    super.dispose();
  }

  Future<void> _initHome() async {
    await _ensureMyProfile();
    await _loadChats();
    await _loadContacts();
    _subscribeRealtime();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 45), (_) {
      _pingOnline();
    });
  }

  Future<void> _pingOnline() async {
    try {
      await supabase
          .from('profiles')
          .update({'last_seen': DateTime.now().toUtc().toIso8601String()})
          .eq('id', _myId);
    } catch (_) {}
  }

  Future<void> _ensureMyProfile() async {
    try {
      JsonMap? row = await supabase
          .from('profiles')
          .select()
          .eq('id', _myId)
          .maybeSingle();

      if (row == null) {
        final user = supabase.auth.currentUser!;
        final meta = user.userMetadata ?? {};
        final fallbackName = (meta['display_name'] ?? 'Пользователь').toString();
        final fallbackUname =
            (meta['username'] ?? 'user_${_myId.substring(0, 6)}')
                .toString()
                .toLowerCase();
        await supabase.from('profiles').upsert({
          'id': _myId,
          'email': user.email ?? '',
          'username': fallbackUname,
          'display_name': fallbackName,
          'bio': '',
        });
        row = await supabase
            .from('profiles')
            .select()
            .eq('id', _myId)
            .maybeSingle();
      }

      final JsonMap? finalRow = row;
      if (finalRow != null && mounted) {
        setState(() => myProfile = WostProfile.fromMap(finalRow));
      }
      _pingOnline();
    } catch (_) {}
  }

  void _subscribeRealtime() {
    _realtimeChannel = supabase
        .channel('wost_home_v3_$_myId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'messages',
          callback: (_) => _loadChats(silent: true),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'chat_members',
          callback: (_) => _loadChats(silent: true),
        )
        .subscribe();
  }

  Future<void> _loadChats({bool silent = false}) async {
    if (!silent && mounted) setState(() => loading = true);
    try {
      final memberships = await supabase
          .from('chat_members')
          .select('chat_id')
          .eq('user_id', _myId);

      final chatIds =
          (memberships as List).map((e) => e['chat_id'] as String).toList();

      if (chatIds.isEmpty) {
        if (mounted) {
          setState(() {
            chats = [];
            loading = false;
          });
        }
        return;
      }

      final chatsRows =
          await supabase.from('chats').select().inFilter('id', chatIds);

      final allMembersRows = await supabase
          .from('chat_members')
          .select('chat_id, user_id, profiles(*)')
          .inFilter('chat_id', chatIds);

      final recentMsgs = await supabase
          .from('messages')
          .select()
          .inFilter('chat_id', chatIds)
          .order('created_at', ascending: false)
          .limit(300);

      final Map<String, JsonList> membersByChat = {};
      for (final row in (allMembersRows as List)) {
        final cid = row['chat_id'] as String;
        membersByChat
            .putIfAbsent(cid, () => <JsonMap>[])
            .add(row as JsonMap);
      }

      final Map<String, JsonMap> lastMsgByChat = {};
      final Map<String, int> unreadByChat = {};
      for (final m in (recentMsgs as List)) {
        final map = m as JsonMap;
        final cid = map['chat_id'] as String;
        lastMsgByChat.putIfAbsent(cid, () => map);
        if (map['sender_id'] != _myId && map['is_read'] != true) {
          unreadByChat[cid] = (unreadByChat[cid] ?? 0) + 1;
        }
      }

      final List<WostChatSummary> loaded = [];
      for (final c in (chatsRows as List)) {
        final chatMap = c as JsonMap;
        final cid = chatMap['id'] as String;
        final isGroup = chatMap['is_group'] == true;
        final isChannel = chatMap['is_channel'] == true;
        final title = (chatMap['title'] ?? '') as String;
        final chatAvatar = chatMap['avatar_url'] as String?;
        final members = membersByChat[cid] ?? [];

        WostProfile? other;
        for (final m in members) {
          if (m['user_id'] != _myId && m['profiles'] != null) {
            other = WostProfile.fromMap(m['profiles'] as JsonMap);
            break;
          }
        }

        final isSaved =
            !isGroup && !isChannel && other == null && title == 'Избранное';

        final lastM = lastMsgByChat[cid];
        final lastText = lastM != null
            ? (lastM['content'] ?? '') as String
            : 'Нет сообщений';
        final lastAt = lastM != null
            ? DateTime.tryParse(lastM['created_at'].toString())
            : DateTime.tryParse(chatMap['created_at'].toString());

        loaded.add(
          WostChatSummary(
            id: cid,
            isGroup: isGroup,
            isChannel: isChannel,
            isSaved: isSaved,
            title: title,
            avatarUrl: chatAvatar,
            otherUser: other,
            lastMessage: lastText,
            lastMessageAt: lastAt,
            unreadCount: unreadByChat[cid] ?? 0,
          ),
        );
      }

      loaded.sort((a, b) {
        if (a.isSaved != b.isSaved) return a.isSaved ? -1 : 1;
        final ta = a.lastMessageAt ?? DateTime(2000);
        final tb = b.lastMessageAt ?? DateTime(2000);
        return tb.compareTo(ta);
      });

      if (mounted) {
        setState(() {
          chats = loaded;
          loading = false;
        });
      }
      _loadContacts();
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _loadContacts() async {
    try {
      final Set<String> ids = {};
      ids.addAll(widget.settings.savedContactIds);
      for (final c in chats) {
        if (!c.isGroup && !c.isChannel && c.otherUser != null) {
          ids.add(c.otherUser!.id);
        }
      }
      ids.remove(_myId);

      if (ids.isEmpty) {
        if (mounted) setState(() => contactProfiles = []);
        return;
      }

      final rows = await supabase
          .from('profiles')
          .select()
          .inFilter('id', ids.toList());

      final list = (rows as List)
          .map((e) => WostProfile.fromMap(e as JsonMap))
          .toList();

      list.sort((a, b) => widget.settings
          .resolveProfileName(a)
          .toLowerCase()
          .compareTo(widget.settings.resolveProfileName(b).toLowerCase()));

      if (mounted) {
        setState(() => contactProfiles = list);
      }
    } catch (_) {}
  }

  void _switchTab(int index) {
    if (currentTab == index) return;
    setState(() => currentTab = index);
    _pageCtrl.animateToPage(
      index,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _openOrCreateDirectChat(WostProfile target) async {
    if (target.id == _myId) {
      await _openSavedMessages();
      return;
    }

    for (final c in chats) {
      if (!c.isGroup && !c.isChannel && c.otherUser?.id == target.id) {
        _navigateToChat(c);
        return;
      }
    }

    try {
      final newChat = await supabase
          .from('chats')
          .insert({'is_group': false, 'is_channel': false})
          .select()
          .single();

      await supabase.from('chat_members').insert([
        {'chat_id': newChat['id'], 'user_id': _myId, 'role': 'member'},
        {'chat_id': newChat['id'], 'user_id': target.id, 'role': 'member'},
      ]);

      final summary = WostChatSummary(
        id: newChat['id'] as String,
        isGroup: false,
        isChannel: false,
        isSaved: false,
        title: '',
        otherUser: target,
        lastMessage: 'Чат создан',
        lastMessageAt: DateTime.now(),
      );
      await _loadChats(silent: true);
      if (mounted) _navigateToChat(summary);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Ошибка создания чата: $e')));
    }
  }

  Future<void> _joinAndOpenChat(JsonMap chatRow) async {
    final cid = chatRow['id'] as String;
    for (final c in chats) {
      if (c.id == cid) {
        _navigateToChat(c);
        return;
      }
    }
    try {
      await supabase.from('chat_members').upsert({
        'chat_id': cid,
        'user_id': _myId,
        'role': 'member',
      });
      final summary = WostChatSummary(
        id: cid,
        isGroup: chatRow['is_group'] == true,
        isChannel: chatRow['is_channel'] == true,
        isSaved: false,
        title: (chatRow['title'] ?? 'Чат') as String,
        avatarUrl: chatRow['avatar_url'] as String?,
        lastMessage: 'Вы присоединились',
        lastMessageAt: DateTime.now(),
      );
      await _loadChats(silent: true);
      if (mounted) _navigateToChat(summary);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Ошибка входа в чат: $e')));
    }
  }

  Future<void> _openSavedMessages() async {
    for (final c in chats) {
      if (c.isSaved) {
        _navigateToChat(c);
        return;
      }
    }
    try {
      final saved = await supabase
          .from('chats')
          .insert({
            'is_group': false,
            'is_channel': false,
            'title': 'Избранное',
          })
          .select()
          .single();
      await supabase.from('chat_members').insert({
        'chat_id': saved['id'],
        'user_id': _myId,
        'role': 'owner',
      });
      await _loadChats(silent: true);
      final summary = WostChatSummary(
        id: saved['id'] as String,
        isGroup: false,
        isChannel: false,
        isSaved: true,
        title: 'Избранное',
        lastMessage: '',
        lastMessageAt: DateTime.now(),
      );
      if (mounted) _navigateToChat(summary);
    } catch (_) {}
  }

  void _navigateToChat(WostChatSummary chat) {
    Navigator.push(
      context,
      WostPageRoute(
        page: ChatScreen(
          settings: widget.settings,
          chat: chat,
        ),
      ),
    ).then((_) => _loadChats(silent: true));
  }

  void _openGlobalSearch() {
    Navigator.push(
      context,
      WostPageRoute(
        page: GlobalSearchScreen(
          settings: widget.settings,
          existingChats: chats,
          onSelectChat: (chat) {
            Navigator.pop(context);
            _navigateToChat(chat);
          },
          onSelectUser: (user) {
            Navigator.pop(context);
            _openOrCreateDirectChat(user);
          },
          onSelectGroupOrChannel: (row) {
            Navigator.pop(context);
            _joinAndOpenChat(row);
          },
        ),
      ),
    );
  }

  void _openRenameContactDialog(WostProfile user) {
    final s = widget.settings;
    final ctrl = TextEditingController(
      text: s.contactAliases[user.id] ?? user.displayName,
    );
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: s.surfaceColor,
        title: Text('Записать контакт', style: TextStyle(color: s.textColor)),
        content: TextField(
          controller: ctrl,
          style: TextStyle(color: s.textColor),
          decoration: InputDecoration(
            labelText: 'Имя (как будет видно у тебя)',
            labelStyle: TextStyle(color: s.subTextColor),
            filled: true,
            fillColor: s.bgColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отмена'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: s.accentColor),
            onPressed: () {
              s.saveContact(user.id, customName: ctrl.text);
              _loadContacts();
              Navigator.pop(ctx);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  void _showChatLongPressMenu(WostChatSummary chat) {
    final s = widget.settings;
    final customFolders =
        s.folders.where((f) => f.kind == WostFolderKind.custom).toList();
    showModalBottomSheet(
      context: context,
      backgroundColor: s.surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (chat.otherUser != null)
                ListTile(
                  leading: Icon(Icons.edit_note_rounded, color: s.accentColor),
                  title: Text('Переименовать контакт',
                      style: TextStyle(color: s.textColor)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _openRenameContactDialog(chat.otherUser!);
                  },
                ),
              for (final f in customFolders)
                ListTile(
                  leading: Icon(
                    f.chatIds.contains(chat.id)
                        ? Icons.folder_rounded
                        : Icons.folder_outlined,
                    color: s.accentColor,
                  ),
                  title: Text(
                    f.chatIds.contains(chat.id)
                        ? 'Убрать из папки «${f.name}»'
                        : 'Добавить в папку «${f.name}»',
                    style: TextStyle(color: s.textColor),
                  ),
                  onTap: () {
                    s.toggleChatInFolder(f.id, chat.id);
                    Navigator.pop(ctx);
                  },
                ),
              ListTile(
                leading: Icon(Icons.create_new_folder_outlined,
                    color: s.subTextColor),
                title: Text('Управление папками',
                    style: TextStyle(color: s.textColor)),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    WostPageRoute(
                      page: ManageFoldersScreen(
                        settings: s,
                        allChats: chats,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<WostChatSummary> _chatsForCurrentFolder(WostSettings s) {
    if (s.folders.isEmpty) return chats;
    final active = s.folders.firstWhere(
      (f) => f.id == selectedFolderId,
      orElse: () => s.folders.first,
    );
    switch (active.kind) {
      case WostFolderKind.all:
        return chats;
      case WostFolderKind.personal:
        return chats.where((c) => !c.isGroup && !c.isChannel).toList();
      case WostFolderKind.groups:
        return chats.where((c) => c.isGroup).toList();
      case WostFolderKind.channels:
        return chats.where((c) => c.isChannel).toList();
      case WostFolderKind.custom:
        return chats.where((c) => active.chatIds.contains(c.id)).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.settings,
      builder: (context, _) {
        final s = widget.settings;
        return Scaffold(
          backgroundColor: s.bgColor,
          body: Stack(
            children: [
              SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    // ВЕРХНЯЯ ШАПКА ПО ЭСКИЗУ:
                    // слева шестерёнка, сверху центр под камеру, справа круглая аватарка
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Левая шестерёнка -> Настройки
                          InkWell(
                            borderRadius: BorderRadius.circular(24),
                            onTap: () {
                              Navigator.push(
                                context,
                                WostPageRoute(
                                  page: SettingsScreen(
                                    settings: s,
                                    profile: myProfile,
                                    allChats: chats,
                                    onProfileUpdated: _ensureMyProfile,
                                  ),
                                ),
                              );
                            },
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: s.surfaceColor,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: s.dividerColor,
                                  width: 1,
                                ),
                              ),
                              child: Icon(
                                Icons.settings_rounded,
                                color: s.textColor,
                                size: 24,
                              ),
                            ),
                          ),
                          // Центр свободен под фронтальную камеру телефона
                          const SizedBox(width: 44),
                          // Правая аватарка -> Профиль
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                WostPageRoute(
                                  page: ProfileScreen(
                                    settings: s,
                                    profile: myProfile,
                                    onProfileUpdated: _ensureMyProfile,
                                    onOpenSaved: _openSavedMessages,
                                  ),
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: s.accentColor,
                                  width: 2,
                                ),
                              ),
                              child: WostAvatar(
                                imageUrl: myProfile?.avatarUrl,
                                letter: myProfile?.avatarLetter ?? 'W',
                                size: 40,
                                gradient: [
                                  s.accentColor,
                                  const Color(0xFF6366F1),
                                ],
                                borderBgColor: s.bgColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ЧУТЬ НИЖЕ ПОСЕРЕДИНЕ — НАЗВАНИЕ МЕССЕНДЖЕРА WOST
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Wost',
                            style: TextStyle(
                              color: s.textColor,
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                            ),
                          ),
                          if (s.passcode != null) ...[
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: s.lockApp,
                              child: Icon(
                                Icons.lock_open_rounded,
                                size: 18,
                                color: s.subTextColor,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    // ПЛАВНОЕ ПЕРЕКЛЮЧЕНИЕ: КОНТАКТЫ (0) <-> ЧАТЫ (1)
                    Expanded(
                      child: PageView(
                        controller: _pageCtrl,
                        onPageChanged: (idx) {
                          setState(() => currentTab = idx);
                        },
                        children: [
                          _buildContactsPage(s),
                          _buildChatsPage(s),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // НИЖНИЕ КНОПКИ ПО ЭСКИЗУ:
              // слева Контакты, центр пустой под свайп телефона, справа Чаты
              Positioned(
                left: 24,
                right: 24,
                bottom: MediaQuery.of(context).padding.bottom + 14,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _bottomCircleButton(
                      s: s,
                      icon: currentTab == 0
                          ? Icons.person_rounded
                          : Icons.person_outline_rounded,
                      active: currentTab == 0,
                      onTap: () => _switchTab(0),
                    ),
                    _bottomCircleButton(
                      s: s,
                      icon: currentTab == 1
                          ? Icons.chat_bubble_rounded
                          : Icons.chat_bubble_outline_rounded,
                      active: currentTab == 1,
                      onTap: () => _switchTab(1),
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

  Widget _bottomCircleButton({
    required WostSettings s,
    required IconData icon,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active ? s.accentColor : s.surfaceColor.withAlpha(240),
          border: Border.all(
            color: active ? s.accentColor : s.dividerColor,
            width: 1.8,
          ),
          boxShadow: [
            BoxShadow(
              color: active
                  ? s.accentColor.withAlpha(110)
                  : Colors.black.withAlpha(50),
              blurRadius: active ? 16 : 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(
          icon,
          color: active ? Colors.white : s.subTextColor,
          size: 27,
        ),
      ),
    );
  }

  // СТРАНИЦА ЧАТОВ (ПО ЭСКИЗУ)
  Widget _buildChatsPage(WostSettings s) {
    final visibleChats = _chatsForCurrentFolder(s);
    final hasFolders = s.folders.isNotEmpty;

    final activeFolderId = hasFolders
        ? (s.folders.any((f) => f.id == selectedFolderId)
            ? selectedFolderId
            : s.folders.first.id)
        : null;

    return Column(
      children: [
        // Зона папок (появляется если есть папки, исчезает если убрать все) + Поиск справа
        AnimatedSize(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 14, 14),
            child: hasFolders
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Зона для папок с чатами
                      Expanded(
                        child: Container(
                          height: 62,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 8),
                          decoration: BoxDecoration(
                            color: s.surfaceColor,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: s.dividerColor,
                              width: 1.2,
                            ),
                          ),
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              for (final folder in s.folders)
                                GestureDetector(
                                  onTap: () => setState(
                                      () => selectedFolderId = folder.id),
                                  onLongPress: () =>
                                      _confirmDeleteFolder(s, folder),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOutCubic,
                                    margin: const EdgeInsets.only(right: 6),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 15),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: activeFolderId == folder.id
                                          ? s.accentColor
                                          : s.bgColor.withAlpha(140),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Text(
                                      folder.name,
                                      style: TextStyle(
                                        color: activeFolderId == folder.id
                                            ? Colors.white
                                            : s.textColor,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                ),
                              // Кнопка "+" для быстрого добавления/управления папками
                              GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    WostPageRoute(
                                      page: ManageFoldersScreen(
                                        settings: s,
                                        allChats: chats,
                                      ),
                                    ),
                                  );
                                },
                                child: Container(
                                  width: 40,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: s.bgColor.withAlpha(140),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Icon(
                                    Icons.add_rounded,
                                    color: s.accentColor,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Вертикальная капсула "ПОИСК ЧАТОВ" как на эскизе
                      GestureDetector(
                        onTap: _openGlobalSearch,
                        child: Container(
                          width: 38,
                          height: 112,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: s.surfaceColor,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: s.dividerColor,
                              width: 1.2,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.search_rounded,
                                size: 17,
                                color: s.accentColor,
                              ),
                              const SizedBox(height: 5),
                              Expanded(
                                child: Center(
                                  child: RotatedBox(
                                    quarterTurns: 1,
                                    child: Text(
                                      'ПОИСК ЧАТОВ',
                                      maxLines: 1,
                                      overflow: TextOverflow.clip,
                                      style: TextStyle(
                                        color: s.textColor,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      GestureDetector(
                        onTap: _openGlobalSearch,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: s.surfaceColor,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: s.dividerColor,
                              width: 1.2,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.search_rounded,
                                  size: 18, color: s.accentColor),
                              const SizedBox(width: 8),
                              Text(
                                'Поиск чатов',
                                style: TextStyle(
                                  color: s.textColor,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),

        // СПИСОК ЧАТОВ-ПРЯМОКРУГОВ (НЕ НА ВЕСЬ ЭКРАН, ПО ЦЕНТРУ)
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _loadChats,
                  child: visibleChats.isEmpty
                      ? ListView(
                          padding: const EdgeInsets.only(bottom: 100),
                          children: [
                            const SizedBox(height: 70),
                            Icon(Icons.chat_bubble_outline_rounded,
                                size: 54, color: s.subTextColor),
                            const SizedBox(height: 12),
                            Text(
                              'В этой папке пока пусто',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: s.textColor,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Нажми «Поиск чатов» справа,\nчтобы найти людей, группы или каналы',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: s.subTextColor, fontSize: 13),
                            ),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(22, 0, 22, 100),
                          itemCount: visibleChats.length,
                          itemBuilder: (_, i) =>
                              _buildPillChatCard(s, visibleChats[i]),
                        ),
                ),
        ),
      ],
    );
  }

  Widget _buildPillChatCard(WostSettings s, WostChatSummary chat) {
    final online = chat.otherUser?.isOnline ?? false;
    final title = chat.resolvedTitle(s);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: s.surfaceColor,
        shape: StadiumBorder(
          side: BorderSide(color: s.dividerColor, width: 1.1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _navigateToChat(chat),
          onLongPress: () => _showChatLongPressMenu(chat),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(7, 7, 16, 7),
            child: Row(
              children: [
                // Слева круглая аватарка собеседника
                WostAvatar(
                  imageUrl: chat.resolvedAvatarUrl,
                  letter: chat.avatarLetter(s),
                  size: 48,
                  gradient: chat.avatarGradient,
                  showOnline: online,
                  borderBgColor: s.surfaceColor,
                ),
                const SizedBox(width: 12),
                // По центру: выше имя, ниже сообщение
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        children: [
                          if (chat.isGroup)
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: Icon(Icons.group_rounded,
                                  size: 14, color: s.subTextColor),
                            )
                          else if (chat.isChannel)
                            Padding(
                              padding: const EdgeInsets.only(right: 4),
                              child: Icon(Icons.campaign_rounded,
                                  size: 14, color: s.subTextColor),
                            ),
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: s.textColor,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        chat.lastMessage,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: s.subTextColor,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Справа: сверху время, снизу кружок с количеством непрочитанных
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      chat.formattedTime,
                      style: TextStyle(
                        color: s.subTextColor,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 5),
                    if (chat.unreadCount > 0)
                      Container(
                        constraints: const BoxConstraints(
                          minWidth: 22,
                          minHeight: 22,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: s.accentColor,
                          shape: chat.unreadCount < 100
                              ? BoxShape.circle
                              : BoxShape.rectangle,
                          borderRadius: chat.unreadCount < 100
                              ? null
                              : BorderRadius.circular(11),
                        ),
                        child: Text(
                          '${chat.unreadCount}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      )
                    else
                      const SizedBox(height: 22),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _confirmDeleteFolder(WostSettings s, WostFolder folder) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: s.surfaceColor,
        title: Text('Удалить папку «${folder.name}»?',
            style: TextStyle(color: s.textColor)),
        content: Text(
          'Чаты не удалятся. Если убрать все папки, зона папок исчезнет с экрана — её всегда можно вернуть в Настройках.',
          style: TextStyle(color: s.subTextColor),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отмена'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () {
              s.removeFolder(folder.id);
              Navigator.pop(ctx);
            },
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
  }

  // СТРАНИЦА КОНТАКТОВ (ЛЕВАЯ КНОПКА ВНИЗУ)
  Widget _buildContactsPage(WostSettings s) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 12),
          child: Row(
            children: [
              Text(
                'Контакты',
                style: TextStyle(
                  color: s.textColor,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  backgroundColor: s.surfaceColor,
                  foregroundColor: s.accentColor,
                ),
                onPressed: _openGlobalSearch,
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                label: const Text('Найти'),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadContacts,
            child: contactProfiles.isEmpty
                ? ListView(
                    padding: const EdgeInsets.only(bottom: 100),
                    children: [
                      const SizedBox(height: 80),
                      Icon(Icons.people_outline_rounded,
                          size: 56, color: s.subTextColor),
                      const SizedBox(height: 12),
                      Text(
                        'Контактов пока нет',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: s.textColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Нажми «Найти» сверху, чтобы добавить\nдрузей по @юзернейму',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: s.subTextColor, fontSize: 13),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(22, 0, 22, 100),
                    itemCount: contactProfiles.length,
                    itemBuilder: (_, i) {
                      final u = contactProfiles[i];
                      final savedName = s.resolveProfileName(u);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Material(
                          color: s.surfaceColor,
                          shape: StadiumBorder(
                            side: BorderSide(color: s.dividerColor, width: 1.1),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => _openOrCreateDirectChat(u),
                            onLongPress: () => _openRenameContactDialog(u),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(7, 7, 14, 7),
                              child: Row(
                                children: [
                                  WostAvatar(
                                    imageUrl: u.avatarUrl,
                                    letter: savedName.characters.first
                                        .toUpperCase(),
                                    size: 46,
                                    gradient: [
                                      s.accentColor,
                                      const Color(0xFF6366F1),
                                    ],
                                    showOnline: u.isOnline,
                                    borderBgColor: s.surfaceColor,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          savedName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: s.textColor,
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '@${u.username} • ${u.statusText}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: s.subTextColor,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(Icons.edit_outlined,
                                        size: 19, color: s.subTextColor),
                                    onPressed: () =>
                                        _openRenameContactDialog(u),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

// ==========================================
// ГЛОБАЛЬНЫЙ ПОИСК (ЧАТЫ, ВСЕ ЛЮДИ, ГРУППЫ, КАНАЛЫ)
// ==========================================

class GlobalSearchScreen extends StatefulWidget {
  final WostSettings settings;
  final List<WostChatSummary> existingChats;
  final ValueChanged<WostChatSummary> onSelectChat;
  final ValueChanged<WostProfile> onSelectUser;
  final ValueChanged<JsonMap> onSelectGroupOrChannel;

  const GlobalSearchScreen({
    super.key,
    required this.settings,
    required this.existingChats,
    required this.onSelectChat,
    required this.onSelectUser,
    required this.onSelectGroupOrChannel,
  });

  @override
  State<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends State<GlobalSearchScreen> {
  final _ctrl = TextEditingController();
  bool loading = true;
  List<WostProfile> foundUsers = [];
  JsonList foundGroups = [];
  Timer? _debounce;

  String get _myId => supabase.auth.currentUser!.id;

  @override
  void initState() {
    super.initState();
    _runSearch('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _onChanged(String val) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 280), () {
      _runSearch(val);
    });
    setState(() {});
  }

  Future<void> _runSearch(String raw) async {
    setState(() => loading = true);
    final clean = raw.trim().replaceAll('@', '');
    try {
      final userRows = clean.isEmpty
          ? await supabase
              .from('profiles')
              .select()
              .order('created_at', ascending: false)
              .limit(25)
          : await supabase
              .from('profiles')
              .select()
              .or('username.ilike.%$clean%,display_name.ilike.%$clean%')
              .limit(25);

      final groupRows = clean.isEmpty
          ? await supabase
              .from('chats')
              .select()
              .or('is_group.eq.true,is_channel.eq.true')
              .order('created_at', ascending: false)
              .limit(20)
          : await supabase
              .from('chats')
              .select()
              .or('is_group.eq.true,is_channel.eq.true')
              .ilike('title', '%$clean%')
              .limit(20);

      if (!mounted) return;
      setState(() {
        foundUsers = (userRows as List)
            .map((e) => WostProfile.fromMap(e as JsonMap))
            .toList();
        foundGroups =
            (groupRows as List).map((e) => e as JsonMap).toList();
        loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _createGroupOrChannel(bool isChannel) async {
    final s = widget.settings;
    final nameCtrl = TextEditingController();
    final createdTitle = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: s.surfaceColor,
        title: Text(
          isChannel ? 'Создать канал' : 'Создать группу',
          style: TextStyle(color: s.textColor),
        ),
        content: TextField(
          controller: nameCtrl,
          style: TextStyle(color: s.textColor),
          decoration: InputDecoration(
            hintText: isChannel ? 'Название канала' : 'Название группы',
            hintStyle: TextStyle(color: s.subTextColor),
            filled: true,
            fillColor: s.bgColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отмена'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: s.accentColor),
            onPressed: () => Navigator.pop(ctx, nameCtrl.text.trim()),
            child: const Text('Создать'),
          ),
        ],
      ),
    );
    if (createdTitle == null || createdTitle.isEmpty) return;

    try {
      final created = await supabase
          .from('chats')
          .insert({
            'is_group': !isChannel,
            'is_channel': isChannel,
            'title': createdTitle,
          })
          .select()
          .single();
      await supabase.from('chat_members').insert({
        'chat_id': created['id'],
        'user_id': _myId,
        'role': 'owner',
      });
      await supabase.from('messages').insert({
        'chat_id': created['id'],
        'sender_id': _myId,
        'content': isChannel
            ? 'Канал «$createdTitle» создан!'
            : 'Группа «$createdTitle» создана!',
      });
      widget.onSelectGroupOrChannel(created);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Ошибка: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final q = _ctrl.text.trim().toLowerCase().replaceAll('@', '');

    final matchingChats = q.isEmpty
        ? <WostChatSummary>[]
        : widget.existingChats.where((c) {
            final t = c.resolvedTitle(s).toLowerCase();
            final u = c.otherUser?.username.toLowerCase() ?? '';
            return t.contains(q) ||
                u.contains(q) ||
                c.lastMessage.toLowerCase().contains(q);
          }).toList();

    return Scaffold(
      backgroundColor: s.bgColor,
      appBar: AppBar(
        backgroundColor: s.appBarColor,
        title: TextField(
          controller: _ctrl,
          autofocus: true,
          style: const TextStyle(color: Colors.white, fontSize: 16),
          decoration: const InputDecoration(
            hintText: 'Поиск людей (@), чатов, каналов...',
            hintStyle: TextStyle(color: Colors.white70),
            border: InputBorder.none,
          ),
          onChanged: _onChanged,
        ),
        actions: [
          if (_ctrl.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                _ctrl.clear();
                _runSearch('');
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: s.accentColor,
                    side: BorderSide(color: s.dividerColor),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () => _createGroupOrChannel(false),
                  icon: const Icon(Icons.group_add_outlined, size: 18),
                  label: const Text('Новая группа'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: s.accentColor,
                    side: BorderSide(color: s.dividerColor),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () => _createGroupOrChannel(true),
                  icon: const Icon(Icons.campaign_outlined, size: 18),
                  label: const Text('Новый канал'),
                ),
              ),
            ],
          ),
          if (matchingChats.isNotEmpty) ...[
            _sectionLabel(s, 'МОИ ЧАТЫ'),
            for (final c in matchingChats)
              _searchTile(
                s,
                avatarUrl: c.resolvedAvatarUrl,
                letter: c.avatarLetter(s),
                gradient: c.avatarGradient,
                title: c.resolvedTitle(s),
                subtitle: c.lastMessage,
                onTap: () => widget.onSelectChat(c),
              ),
          ],
          _sectionLabel(s, 'ЛЮДИ В WOST'),
          if (loading)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (foundUsers.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text('Пользователи не найдены',
                  style: TextStyle(color: s.subTextColor)),
            )
          else
            for (final u in foundUsers)
              _searchTile(
                s,
                avatarUrl: u.avatarUrl,
                letter: u.avatarLetter,
                gradient: [s.accentColor, const Color(0xFF6366F1)],
                title: u.id == _myId
                    ? '${u.displayName} (Вы)'
                    : s.resolveProfileName(u),
                subtitle: '@${u.username} • ${u.statusText}',
                onTap: () => widget.onSelectUser(u),
              ),
          if (!loading && foundGroups.isNotEmpty) ...[
            _sectionLabel(s, 'ГРУППЫ И КАНАЛЫ'),
            for (final g in foundGroups)
              _searchTile(
                s,
                avatarUrl: g['avatar_url'] as String?,
                letter: ((g['title'] ?? 'W').toString().isNotEmpty
                    ? (g['title'] as String).characters.first.toUpperCase()
                    : 'W'),
                gradient: const [Color(0xFF10B981), Color(0xFF059669)],
                title: (g['title'] ?? 'Чат') as String,
                subtitle: g['is_channel'] == true ? 'Канал' : 'Группа',
                onTap: () => widget.onSelectGroupOrChannel(g),
              ),
          ],
        ],
      ),
    );
  }

  Widget _sectionLabel(WostSettings s, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8, left: 4),
      child: Text(
        text,
        style: TextStyle(
          color: s.accentColor,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _searchTile(
    WostSettings s, {
    required String? avatarUrl,
    required String letter,
    required List<Color> gradient,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: s.surfaceColor,
        shape: StadiumBorder(side: BorderSide(color: s.dividerColor)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(7, 7, 16, 7),
            child: Row(
              children: [
                WostAvatar(
                  imageUrl: avatarUrl,
                  letter: letter,
                  size: 44,
                  gradient: gradient,
                  borderBgColor: s.surfaceColor,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: s.textColor,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: s.subTextColor, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ==========================================
// ПРОФИЛЬ ПОЛЬЗОВАТЕЛЯ (С ЗАГРУЗКОЙ АВАТАРКИ)
// ==========================================

class ProfileScreen extends StatefulWidget {
  final WostSettings settings;
  final WostProfile? profile;
  final Future<void> Function() onProfileUpdated;
  final VoidCallback onOpenSaved;

  const ProfileScreen({
    super.key,
    required this.settings,
    required this.profile,
    required this.onProfileUpdated,
    required this.onOpenSaved,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  WostProfile? currentProfile;
  bool uploadingAvatar = false;

  @override
  void initState() {
    super.initState();
    currentProfile = widget.profile;
  }

  Future<void> _pickAndUploadAvatar() async {
    final p = currentProfile;
    if (p == null) return;
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 600,
        imageQuality: 82,
      );
      if (picked == null) return;

      setState(() => uploadingAvatar = true);
      final Uint8List bytes = await picked.readAsBytes();
      final ext = picked.name.contains('.')
          ? picked.name.split('.').last.toLowerCase()
          : 'jpg';
      final mime = ext == 'png' ? 'image/png' : 'image/jpeg';
      final path =
          'avatars/${p.id}_${DateTime.now().millisecondsSinceEpoch}.$ext';

      await supabase.storage.from('wost_media').uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: mime),
          );

      final url = supabase.storage.from('wost_media').getPublicUrl(path);
      await supabase
          .from('profiles')
          .update({'avatar_url': url}).eq('id', p.id);

      await widget.onProfileUpdated();
      final fresh = await supabase
          .from('profiles')
          .select()
          .eq('id', p.id)
          .maybeSingle();

      final JsonMap? freshData = fresh;
      if (freshData != null && mounted) {
        setState(() => currentProfile = WostProfile.fromMap(freshData));
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Аватарка обновлена!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Не удалось загрузить фото: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => uploadingAvatar = false);
    }
  }

  void _editProfileDialog() {
    final s = widget.settings;
    final p = currentProfile;
    if (p == null) return;

    final nameCtrl = TextEditingController(text: p.displayName);
    final unameCtrl = TextEditingController(text: p.username);
    final bioCtrl = TextEditingController(text: p.bio);
    String? err;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: s.surfaceColor,
          title: Text('Изменить профиль', style: TextStyle(color: s.textColor)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _field(s, nameCtrl, 'Имя'),
                const SizedBox(height: 10),
                _field(s, unameCtrl, 'Юзернейм (без @)'),
                const SizedBox(height: 10),
                _field(s, bioCtrl, 'О себе'),
                if (err != null) ...[
                  const SizedBox(height: 10),
                  Text(err!, style: const TextStyle(color: Colors.redAccent)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Отмена'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: s.accentColor),
              onPressed: () async {
                final newName = nameCtrl.text.trim();
                final newUname =
                    unameCtrl.text.trim().replaceAll('@', '').toLowerCase();
                final newBio = bioCtrl.text.trim();

                if (newName.length < 2) {
                  setModalState(() => err = 'Имя слишком короткое');
                  return;
                }
                if (!RegExp(r'^[a-z0-9_]{3,24}$').hasMatch(newUname)) {
                  setModalState(
                      () => err = 'Юзернейм: 3-24 символа (a-z, 0-9, _)');
                  return;
                }

                try {
                  if (newUname != p.username.toLowerCase()) {
                    final free = await supabase.rpc(
                      'is_username_available',
                      params: {'uname': newUname},
                    );
                    if (free != true) {
                      setModalState(
                          () => err = 'Юзернейм @$newUname уже занят!');
                      return;
                    }
                  }

                  await supabase.from('profiles').update({
                    'display_name': newName,
                    'username': newUname,
                    'bio': newBio,
                  }).eq('id', p.id);

                  await widget.onProfileUpdated();
                  final fresh = await supabase
                      .from('profiles')
                      .select()
                      .eq('id', p.id)
                      .maybeSingle();

                  final JsonMap? freshData = fresh;
                  if (freshData != null && mounted) {
                    setState(
                        () => currentProfile = WostProfile.fromMap(freshData));
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                } catch (e) {
                  setModalState(() => err = 'Ошибка: $e');
                }
              },
              child: const Text('Сохранить'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(WostSettings s, TextEditingController ctrl, String label) {
    return TextField(
      controller: ctrl,
      style: TextStyle(color: s.textColor),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: s.subTextColor),
        filled: true,
        fillColor: s.bgColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final p = currentProfile;

    return Scaffold(
      backgroundColor: s.bgColor,
      appBar: AppBar(
        backgroundColor: s.appBarColor,
        title: const Text('Мой профиль'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_rounded),
            onPressed: _editProfileDialog,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: GestureDetector(
              onTap: uploadingAvatar ? null : _pickAndUploadAvatar,
              child: Stack(
                children: [
                  WostAvatar(
                    imageUrl: p?.avatarUrl,
                    letter: p?.avatarLetter ?? 'W',
                    size: 112,
                    gradient: [s.accentColor, const Color(0xFF6366F1)],
                    borderBgColor: s.bgColor,
                  ),
                  Positioned(
                    right: 2,
                    bottom: 2,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: s.accentColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: s.bgColor, width: 2.5),
                      ),
                      child: uploadingAvatar
                          ? const Padding(
                              padding: EdgeInsets.all(8),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.camera_alt_rounded,
                              color: Colors.white, size: 18),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            p?.displayName ?? 'Профиль',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: s.textColor,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Нажми на фото, чтобы поменять аватарку',
            textAlign: TextAlign.center,
            style: TextStyle(color: s.subTextColor, fontSize: 12.5),
          ),
          const SizedBox(height: 22),
          Container(
            decoration: BoxDecoration(
              color: s.surfaceColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.alternate_email_rounded,
                      color: s.accentColor),
                  title: Text(
                    p != null ? '@${p.username}' : '',
                    style: TextStyle(
                        color: s.textColor, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text('Юзернейм',
                      style: TextStyle(color: s.subTextColor)),
                ),
                Divider(height: 1, color: s.dividerColor),
                ListTile(
                  leading: Icon(Icons.email_outlined, color: s.accentColor),
                  title: Text(p?.email ?? '',
                      style: TextStyle(color: s.textColor)),
                  subtitle:
                      Text('Почта', style: TextStyle(color: s.subTextColor)),
                ),
                Divider(height: 1, color: s.dividerColor),
                ListTile(
                  leading:
                      Icon(Icons.info_outline_rounded, color: s.accentColor),
                  title: Text(
                    (p?.bio.isNotEmpty ?? false) ? p!.bio : 'Не указано',
                    style: TextStyle(color: s.textColor),
                  ),
                  subtitle:
                      Text('О себе', style: TextStyle(color: s.subTextColor)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 50,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: s.accentColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              onPressed: () {
                Navigator.pop(context);
                widget.onOpenSaved();
              },
              icon: const Icon(Icons.bookmark_rounded),
              label: const Text('Открыть Избранное'),
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// УПРАВЛЕНИЕ ПАПКАМИ ЧАТОВ
// ==========================================

class ManageFoldersScreen extends StatefulWidget {
  final WostSettings settings;
  final List<WostChatSummary> allChats;

  const ManageFoldersScreen({
    super.key,
    required this.settings,
    required this.allChats,
  });

  @override
  State<ManageFoldersScreen> createState() => _ManageFoldersScreenState();
}

class _ManageFoldersScreenState extends State<ManageFoldersScreen> {
  void _createFolderDialog() {
    final s = widget.settings;
    final nameCtrl = TextEditingController();
    WostFolderKind kind = WostFolderKind.custom;
    final Set<String> pickedIds = {};

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: s.surfaceColor,
          title: Text('Новая папка', style: TextStyle(color: s.textColor)),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameCtrl,
                    style: TextStyle(color: s.textColor),
                    decoration: InputDecoration(
                      hintText: 'Название папки (например, Друзья)',
                      hintStyle: TextStyle(color: s.subTextColor),
                      filled: true,
                      fillColor: s.bgColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _kindChip('Свой список', WostFolderKind.custom, kind,
                          (k) => setModalState(() => kind = k)),
                      _kindChip('Все', WostFolderKind.all, kind,
                          (k) => setModalState(() => kind = k)),
                      _kindChip('Личные', WostFolderKind.personal, kind,
                          (k) => setModalState(() => kind = k)),
                      _kindChip('Группы', WostFolderKind.groups, kind,
                          (k) => setModalState(() => kind = k)),
                      _kindChip('Каналы', WostFolderKind.channels, kind,
                          (k) => setModalState(() => kind = k)),
                    ],
                  ),
                  if (kind == WostFolderKind.custom &&
                      widget.allChats.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text('Выбери чаты:',
                        style:
                            TextStyle(color: s.subTextColor, fontSize: 12.5)),
                    const SizedBox(height: 6),
                    for (final c in widget.allChats)
                      CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(c.resolvedTitle(s),
                            style: TextStyle(color: s.textColor, fontSize: 14)),
                        value: pickedIds.contains(c.id),
                        onChanged: (v) {
                          setModalState(() {
                            if (v == true) {
                              pickedIds.add(c.id);
                            } else {
                              pickedIds.remove(c.id);
                            }
                          });
                        },
                      ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Отмена'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: s.accentColor),
              onPressed: () {
                if (nameCtrl.text.trim().isNotEmpty) {
                  s.addFolder(
                    nameCtrl.text.trim(),
                    kind,
                    chatIds: pickedIds.toList(),
                  );
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Добавить'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kindChip(
    String label,
    WostFolderKind val,
    WostFolderKind current,
    ValueChanged<WostFolderKind> onPick,
  ) {
    final s = widget.settings;
    final active = val == current;
    return ChoiceChip(
      label: Text(label),
      selected: active,
      selectedColor: s.accentColor,
      backgroundColor: s.bgColor,
      labelStyle:
          TextStyle(color: active ? Colors.white : s.textColor, fontSize: 12),
      onSelected: (_) => onPick(val),
    );
  }

  String _kindLabel(WostFolderKind kind) {
    switch (kind) {
      case WostFolderKind.all:
        return 'Все чаты';
      case WostFolderKind.personal:
        return 'Только личные';
      case WostFolderKind.groups:
        return 'Только группы';
      case WostFolderKind.channels:
        return 'Только каналы';
      case WostFolderKind.custom:
        return 'Выбранные чаты';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.settings,
      builder: (context, _) {
        final s = widget.settings;
        return Scaffold(
          backgroundColor: s.bgColor,
          appBar: AppBar(
            backgroundColor: s.appBarColor,
            title: const Text('Папки с чатами'),
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: s.accentColor,
            foregroundColor: Colors.white,
            onPressed: _createFolderDialog,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Добавить папку'),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: s.surfaceColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  s.folders.isEmpty
                      ? 'Все папки удалены — зона папок скрыта с главного экрана. Нажми «Добавить папку», чтобы вернуть её.'
                      : 'Добавляй сколько угодно папок. Если удалить все — зона папок полностью исчезнет с главного экрана.',
                  style: TextStyle(color: s.subTextColor, fontSize: 13),
                ),
              ),
              const SizedBox(height: 14),
              for (final f in s.folders)
                Card(
                  color: s.surfaceColor,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  child: ListTile(
                    leading: Icon(Icons.folder_rounded, color: s.accentColor),
                    title: Text(
                      f.name,
                      style: TextStyle(
                          color: s.textColor, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      f.kind == WostFolderKind.custom
                          ? '${_kindLabel(f.kind)} (${f.chatIds.length})'
                          : _kindLabel(f.kind),
                      style: TextStyle(color: s.subTextColor, fontSize: 12.5),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: Colors.redAccent),
                      onPressed: () => s.removeFolder(f.id),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// ==========================================
// ЭКРАН ЖИВОГО ЧАТА (REALTIME)
// ==========================================

class ChatScreen extends StatefulWidget {
  final WostSettings settings;
  final WostChatSummary chat;
  const ChatScreen({
    super.key,
    required this.settings,
    required this.chat,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  late final Stream<JsonList> _messagesStream;
  Map<String, WostProfile> _membersMap = {};

  bool showEmojiPanel = false;
  WostMessage? replyingTo;
  WostMessage? editingMessage;

  String get _myId => supabase.auth.currentUser!.id;

  final List<String> _emojis = const [
    '😀', '😂', '🤣', '😊', '😍', '🥰', '😎', '🤩',
    '🤔', '😮', '😢', '😭', '😡', '🤯', '🥳', '😴',
    '👍', '👎', '👏', '🙌', '🤝', '🙏', '✌️', '👌',
    '❤️', '🧡', '💛', '💚', '💙', '💜', '🖤', '💔',
    '🔥', '⚡', '✨', '💯', '🚀', '👑', '🎉', '💀',
    '👀', '💬', '📸', '🎥', '🎤', '🎵', '🎮', '🏆',
  ];

  @override
  void initState() {
    super.initState();
    _messagesStream = supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('chat_id', widget.chat.id)
        .order('created_at', ascending: true);
    _loadMembers();
    _markAllRead();
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMembers() async {
    try {
      final rows = await supabase
          .from('chat_members')
          .select('user_id, profiles(*)')
          .eq('chat_id', widget.chat.id);
      final map = <String, WostProfile>{};
      for (final r in (rows as List)) {
        if (r['profiles'] != null) {
          final p = WostProfile.fromMap(r['profiles'] as JsonMap);
          map[p.id] = p;
        }
      }
      if (mounted) setState(() => _membersMap = map);
    } catch (_) {}
  }

  Future<void> _markAllRead() async {
    try {
      await supabase
          .from('messages')
          .update({'is_read': true})
          .eq('chat_id', widget.chat.id)
          .neq('sender_id', _myId)
          .eq('is_read', false);
    } catch (_) {}
  }

  Future<void> _sendOrEdit() async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty) return;

    _inputCtrl.clear();
    final editTarget = editingMessage;
    final replyTarget = replyingTo;
    setState(() {
      editingMessage = null;
      replyingTo = null;
    });

    try {
      if (editTarget != null) {
        await supabase
            .from('messages')
            .update({'content': text})
            .eq('id', editTarget.id);
      } else {
        await supabase.from('messages').insert({
          'chat_id': widget.chat.id,
          'sender_id': _myId,
          'msg_type': 'text',
          'content': text,
          'reply_to_id': replyTarget?.id,
        });
      }
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Не удалось отправить: $e')));
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final chat = widget.chat;

    final subtitle = chat.isSaved
        ? 'облачное хранилище'
        : chat.isChannel
            ? 'канал • ${_membersMap.length} уч.'
            : chat.isGroup
                ? 'группа • ${_membersMap.length} уч.'
                : (chat.otherUser?.statusText ?? 'в сети');

    return Scaffold(
      appBar: AppBar(
        backgroundColor: s.appBarColor,
        titleSpacing: 0,
        title: Row(
          children: [
            WostAvatar(
              imageUrl: chat.resolvedAvatarUrl,
              letter: chat.avatarLetter(s),
              size: 40,
              gradient: chat.avatarGradient,
              borderBgColor: s.appBarColor,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    chat.resolvedTitle(s),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Container(
        decoration: s.getChatBackgroundDecoration(),
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder<JsonList>(
                stream: _messagesStream,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final raw = snapshot.data ?? [];
                  final messages = raw.map(WostMessage.fromMap).toList();
                  final msgById = {for (final m in messages) m.id: m};

                  if (messages.any((m) => m.senderId != _myId && !m.isRead)) {
                    _markAllRead();
                  }

                  if (messages.isEmpty) {
                    return Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: s.surfaceColor.withAlpha(200),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          'Сообщений пока нет — напиши первым!',
                          style: TextStyle(color: s.textColor),
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 12),
                    itemCount: messages.length,
                    itemBuilder: (_, i) {
                      final msg = messages[i];
                      final replied = msg.replyToId != null
                          ? msgById[msg.replyToId!]
                          : null;
                      return _bubble(s, msg, replied);
                    },
                  );
                },
              ),
            ),
            if (replyingTo != null || editingMessage != null)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                color: s.surfaceColor,
                child: Row(
                  children: [
                    Icon(
                      editingMessage != null
                          ? Icons.edit_rounded
                          : Icons.reply_rounded,
                      color: s.accentColor,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            editingMessage != null
                                ? 'Редактирование'
                                : 'Ответ на сообщение',
                            style: TextStyle(
                              color: s.accentColor,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            (editingMessage ?? replyingTo)!.content,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: s.textColor, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, size: 18, color: s.subTextColor),
                      onPressed: () {
                        setState(() {
                          replyingTo = null;
                          editingMessage = null;
                          _inputCtrl.clear();
                        });
                      },
                    ),
                  ],
                ),
              ),
            Container(
              color: s.bgColor,
              padding: const EdgeInsets.fromLTRB(6, 6, 8, 8),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        showEmojiPanel
                            ? Icons.keyboard_rounded
                            : Icons.emoji_emotions_outlined,
                        color: s.subTextColor,
                      ),
                      onPressed: () =>
                          setState(() => showEmojiPanel = !showEmojiPanel),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _inputCtrl,
                        style:
                            TextStyle(color: s.textColor, fontSize: s.fontSize),
                        minLines: 1,
                        maxLines: 5,
                        decoration: InputDecoration(
                          hintText: 'Сообщение...',
                          hintStyle: TextStyle(color: s.subTextColor),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 8),
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: _sendOrEdit,
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: s.accentColor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          editingMessage != null
                              ? Icons.check_rounded
                              : Icons.send_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (showEmojiPanel)
              Container(
                height: 210,
                color: s.surfaceColor,
                padding: const EdgeInsets.all(8),
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 8,
                  ),
                  itemCount: _emojis.length,
                  itemBuilder: (_, i) => GestureDetector(
                    onTap: () => _inputCtrl.text += _emojis[i],
                    child: Center(
                      child: Text(_emojis[i],
                          style: const TextStyle(fontSize: 25)),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _bubble(WostSettings s, WostMessage msg, WostMessage? replied) {
    final isMe = msg.senderId == _myId;
    final r = s.bubbleRadius;
    final sender = _membersMap[msg.senderId];
    final senderName =
        sender != null ? s.resolveProfileName(sender) : null;

    return GestureDetector(
      onLongPress: () {
        showModalBottomSheet(
          context: context,
          backgroundColor: s.surfaceColor,
          builder: (ctx) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: Icon(Icons.reply_rounded, color: s.textColor),
                  title:
                      Text('Ответить', style: TextStyle(color: s.textColor)),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() {
                      editingMessage = null;
                      replyingTo = msg;
                    });
                  },
                ),
                ListTile(
                  leading: Icon(Icons.copy_rounded, color: s.textColor),
                  title: Text('Скопировать',
                      style: TextStyle(color: s.textColor)),
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: msg.content));
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Скопировано')),
                    );
                  },
                ),
                if (isMe)
                  ListTile(
                    leading: Icon(Icons.edit_rounded, color: s.textColor),
                    title: Text('Изменить',
                        style: TextStyle(color: s.textColor)),
                    onTap: () {
                      Navigator.pop(ctx);
                      setState(() {
                        replyingTo = null;
                        editingMessage = msg;
                        _inputCtrl.text = msg.content;
                      });
                    },
                  ),
                if (isMe)
                  ListTile(
                    leading: const Icon(Icons.delete_outline_rounded,
                        color: Colors.redAccent),
                    title: const Text('Удалить у всех',
                        style: TextStyle(color: Colors.redAccent)),
                    onTap: () async {
                      Navigator.pop(ctx);
                      await supabase
                          .from('messages')
                          .delete()
                          .eq('id', msg.id);
                    },
                  ),
              ],
            ),
          ),
        );
      },
      child: Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.78,
          ),
          margin: const EdgeInsets.symmetric(vertical: 3),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
          decoration: BoxDecoration(
            color: isMe ? s.accentColor : s.incomingBubbleColor,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(r),
              topRight: Radius.circular(r),
              bottomLeft: Radius.circular(isMe ? r : 4),
              bottomRight: Radius.circular(isMe ? 4 : r),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.chat.isGroup && !isMe && senderName != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    senderName,
                    style: TextStyle(
                      color: s.accentColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              if (replied != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.only(left: 8, top: 2, bottom: 2),
                  decoration: BoxDecoration(
                    border: Border(
                      left: BorderSide(
                        color: isMe ? Colors.white : s.accentColor,
                        width: 2.5,
                      ),
                    ),
                  ),
                  child: Text(
                    replied.content,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isMe ? Colors.white70 : s.subTextColor,
                      fontSize: 12,
                    ),
                  ),
                ),
              Text(
                msg.content,
                style: TextStyle(
                  color: isMe ? Colors.white : s.textColor,
                  fontSize: s.fontSize,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    msg.timeText,
                    style: TextStyle(
                      color: isMe ? Colors.white70 : s.subTextColor,
                      fontSize: 11,
                    ),
                  ),
                  if (isMe) ...[
                    const SizedBox(width: 4),
                    Icon(
                      msg.isRead
                          ? Icons.done_all_rounded
                          : Icons.done_rounded,
                      size: 14,
                      color: Colors.white70,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================
// НАСТРОЙКИ
// ==========================================

class SettingsScreen extends StatelessWidget {
  final WostSettings settings;
  final WostProfile? profile;
  final List<WostChatSummary> allChats;
  final Future<void> Function() onProfileUpdated;

  const SettingsScreen({
    super.key,
    required this.settings,
    required this.profile,
    required this.allChats,
    required this.onProfileUpdated,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        final s = settings;
        return Scaffold(
          backgroundColor: s.bgColor,
          appBar: AppBar(
            backgroundColor: s.appBarColor,
            title: const Text('Настройки'),
          ),
          body: ListView(
            children: [
              const SizedBox(height: 8),
              _section(s, 'ОСНОВНЫЕ'),
              _tile(
                s,
                Icons.folder_rounded,
                const Color(0xFF0EA5E9),
                'Папки с чатами',
                s.folders.isEmpty
                    ? 'Скрыты (0 папок)'
                    : 'Активно папок: ${s.folders.length}',
                () => Navigator.push(
                  context,
                  WostPageRoute(
                    page: ManageFoldersScreen(
                      settings: s,
                      allChats: allChats,
                    ),
                  ),
                ),
              ),
              _tile(
                s,
                Icons.palette_rounded,
                const Color(0xFF8B5CF6),
                'Оформление',
                'Темы, цвета акцентов, обои и шрифт',
                () => Navigator.push(
                  context,
                  WostPageRoute(page: AppearanceScreen(settings: s)),
                ),
              ),
              _tile(
                s,
                Icons.notifications_rounded,
                const Color(0xFFEF4444),
                'Уведомления и звуки',
                s.notificationsEnabled ? 'Включены' : 'Выключены',
                () => Navigator.push(
                  context,
                  WostPageRoute(page: NotificationsScreen(settings: s)),
                ),
              ),
              _tile(
                s,
                Icons.lock_rounded,
                const Color(0xFF10B981),
                'Конфиденциальность',
                s.passcode != null
                    ? 'Код-пароль активен'
                    : 'Приватность и безопасность',
                () => Navigator.push(
                  context,
                  WostPageRoute(page: PrivacyScreen(settings: s)),
                ),
              ),
              _tile(
                s,
                Icons.storage_rounded,
                const Color(0xFF3B82F6),
                'Данные и память',
                'Кэш: ${s.cacheSizeMb} МБ',
                () => Navigator.push(
                  context,
                  WostPageRoute(page: DataStorageScreen(settings: s)),
                ),
              ),
              const SizedBox(height: 12),
              _section(s, 'АККАУНТ'),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0x33EF4444),
                  child: Icon(Icons.logout_rounded, color: Colors.redAccent),
                ),
                title: const Text(
                  'Выйти из аккаунта',
                  style: TextStyle(
                      color: Colors.redAccent, fontWeight: FontWeight.w600),
                ),
                onTap: () async {
                  await supabase.auth.signOut();
                  if (context.mounted) {
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _section(WostSettings s, String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      child: Text(
        text,
        style: TextStyle(
          color: s.accentColor,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _tile(
    WostSettings s,
    IconData icon,
    Color bg,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return ListTile(
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: Colors.white, size: 21),
      ),
      title: Text(title,
          style: TextStyle(color: s.textColor, fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle, style: TextStyle(color: s.subTextColor)),
      trailing: Icon(Icons.chevron_right_rounded, color: s.subTextColor),
      onTap: onTap,
    );
  }
}

// ==========================================
// ЭКРАН БЛОКИРОВКИ, ОФОРМЛЕНИЕ, УВЕДОМЛЕНИЯ, ПРИВАТНОСТЬ, ДАННЫЕ
// ==========================================

class PasscodeLockScreen extends StatefulWidget {
  final WostSettings settings;
  const PasscodeLockScreen({super.key, required this.settings});

  @override
  State<PasscodeLockScreen> createState() => _PasscodeLockScreenState();
}

class _PasscodeLockScreenState extends State<PasscodeLockScreen> {
  String entered = '';
  bool error = false;

  void _press(String digit) {
    if (entered.length >= 4) return;
    setState(() {
      error = false;
      entered += digit;
    });
    if (entered.length == 4 && !widget.settings.unlockApp(entered)) {
      setState(() {
        error = true;
        entered = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    return Scaffold(
      backgroundColor: s.bgColor,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock_rounded, size: 48, color: s.accentColor),
            const SizedBox(height: 16),
            Text(
              'Код-пароль Wost',
              style: TextStyle(
                color: s.textColor,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (i) {
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < entered.length
                        ? s.accentColor
                        : s.subTextColor.withAlpha(60),
                  ),
                );
              }),
            ),
            if (error) ...[
              const SizedBox(height: 12),
              const Text('Неверный код-пароль',
                  style: TextStyle(color: Colors.redAccent)),
            ],
            const SizedBox(height: 36),
            for (final row in [
              ['1', '2', '3'],
              ['4', '5', '6'],
              ['7', '8', '9'],
              ['', '0', '⌫'],
            ])
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: row.map((key) {
                  if (key.isEmpty) return const SizedBox(width: 84, height: 72);
                  return Padding(
                    padding: const EdgeInsets.all(8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(36),
                      onTap: () {
                        if (key == '⌫') {
                          if (entered.isNotEmpty) {
                            setState(() => entered =
                                entered.substring(0, entered.length - 1));
                          }
                        } else {
                          _press(key);
                        }
                      },
                      child: Container(
                        width: 68,
                        height: 68,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: s.surfaceColor,
                        ),
                        child: Text(
                          key,
                          style: TextStyle(
                            fontSize: 24,
                            color: s.textColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }
}

class AppearanceScreen extends StatelessWidget {
  final WostSettings settings;
  const AppearanceScreen({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        final s = settings;
        return Scaffold(
          backgroundColor: s.bgColor,
          appBar: AppBar(
            backgroundColor: s.appBarColor,
            title: const Text('Оформление'),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: s.getChatBackgroundDecoration(),
                  child: Column(
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: s.incomingBubbleColor,
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(s.bubbleRadius),
                              topRight: Radius.circular(s.bubbleRadius),
                              bottomRight: Radius.circular(s.bubbleRadius),
                              bottomLeft: const Radius.circular(4),
                            ),
                          ),
                          child: Text(
                            'Новый дизайн Wost v0.3!',
                            style: TextStyle(
                                color: s.textColor, fontSize: s.fontSize),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: s.accentColor,
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(s.bubbleRadius),
                              topRight: Radius.circular(s.bubbleRadius),
                              bottomLeft: Radius.circular(s.bubbleRadius),
                              bottomRight: const Radius.circular(4),
                            ),
                          ),
                          child: Text(
                            'Всё плавно и по твоему эскизу 🔥',
                            style: TextStyle(
                                color: Colors.white, fontSize: s.fontSize),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Text('Цветовая тема',
                  style: TextStyle(
                      color: s.accentColor, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Row(
                children: [
                  _themeCard(s, 'Ночная', WostThemeType.darkBlue,
                      const Color(0xFF17212B)),
                  _themeCard(
                      s, 'Тёмная', WostThemeType.dark, const Color(0xFF1F1F23)),
                  _themeCard(s, 'AMOLED', WostThemeType.amoled, Colors.black),
                  _themeCard(s, 'Светлая', WostThemeType.light,
                      const Color(0xFFE5E7EB)),
                ],
              ),
              const SizedBox(height: 22),
              Text('Цвет акцента',
                  style: TextStyle(
                      color: s.accentColor, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(s.accentPalette.length, (i) {
                  final color = s.accentPalette[i];
                  final selected = s.accentIndex == i;
                  return GestureDetector(
                    onTap: () => s.updateAndSave(() => s.accentIndex = i),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: selected
                            ? Border.all(color: s.textColor, width: 3)
                            : null,
                      ),
                      child: selected
                          ? const Icon(Icons.check, color: Colors.white)
                          : null,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 22),
              Text('Обои чата',
                  style: TextStyle(
                      color: s.accentColor, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: s.wallpaperNames.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final active = s.wallpaperIndex == i;
                    return ChoiceChip(
                      label: Text(s.wallpaperNames[i]),
                      selected: active,
                      selectedColor: s.accentColor,
                      labelStyle: TextStyle(
                          color: active ? Colors.white : s.textColor),
                      backgroundColor: s.surfaceColor,
                      onSelected: (_) =>
                          s.updateAndSave(() => s.wallpaperIndex = i),
                    );
                  },
                ),
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Размер текста', style: TextStyle(color: s.textColor)),
                  Text('${s.fontSize.round()}',
                      style: TextStyle(
                          color: s.accentColor, fontWeight: FontWeight.bold)),
                ],
              ),
              Slider(
                value: s.fontSize,
                min: 12,
                max: 21,
                divisions: 9,
                activeColor: s.accentColor,
                onChanged: (v) => s.updateAndSave(() => s.fontSize = v),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Скругление углов',
                      style: TextStyle(color: s.textColor)),
                  Text('${s.bubbleRadius.round()}',
                      style: TextStyle(
                          color: s.accentColor, fontWeight: FontWeight.bold)),
                ],
              ),
              Slider(
                value: s.bubbleRadius,
                min: 6,
                max: 24,
                divisions: 9,
                activeColor: s.accentColor,
                onChanged: (v) => s.updateAndSave(() => s.bubbleRadius = v),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _themeCard(
      WostSettings s, String name, WostThemeType type, Color preview) {
    final active = s.themeType == type;
    return Expanded(
      child: GestureDetector(
        onTap: () => s.updateAndSave(() => s.themeType = type),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: preview,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: active ? s.accentColor : s.dividerColor,
              width: active ? 2.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(
                active ? Icons.check_circle_rounded : Icons.circle_outlined,
                color: active
                    ? s.accentColor
                    : (type == WostThemeType.light
                        ? Colors.black45
                        : Colors.white54),
                size: 20,
              ),
              const SizedBox(height: 6),
              Text(
                name,
                style: TextStyle(
                  color: type == WostThemeType.light
                      ? Colors.black87
                      : Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class NotificationsScreen extends StatelessWidget {
  final WostSettings settings;
  const NotificationsScreen({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        final s = settings;
        return Scaffold(
          backgroundColor: s.bgColor,
          appBar: AppBar(
            backgroundColor: s.appBarColor,
            title: const Text('Уведомления и звуки'),
          ),
          body: ListView(
            children: [
              SwitchListTile(
                title: Text('Уведомления Wost',
                    style: TextStyle(color: s.textColor)),
                value: s.notificationsEnabled,
                onChanged: (v) =>
                    s.updateAndSave(() => s.notificationsEnabled = v),
              ),
              SwitchListTile(
                title: Text('Уведомления из групп и каналов',
                    style: TextStyle(color: s.textColor)),
                value: s.groupNotifications,
                onChanged: (v) =>
                    s.updateAndSave(() => s.groupNotifications = v),
              ),
              SwitchListTile(
                title: Text('Звук в приложении',
                    style: TextStyle(color: s.textColor)),
                value: s.soundEnabled,
                onChanged: (v) => s.updateAndSave(() => s.soundEnabled = v),
              ),
              SwitchListTile(
                title: Text('Вибрация', style: TextStyle(color: s.textColor)),
                value: s.vibrationEnabled,
                onChanged: (v) =>
                    s.updateAndSave(() => s.vibrationEnabled = v),
              ),
              SwitchListTile(
                title: Text('Показывать текст сообщения',
                    style: TextStyle(color: s.textColor)),
                value: s.showMessagePreview,
                onChanged: (v) =>
                    s.updateAndSave(() => s.showMessagePreview = v),
              ),
            ],
          ),
        );
      },
    );
  }
}

class PrivacyScreen extends StatelessWidget {
  final WostSettings settings;
  const PrivacyScreen({super.key, required this.settings});

  void _setPasscodeDialog(BuildContext context) {
    final ctrl = TextEditingController();
    final s = settings;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: s.surfaceColor,
        title: Text('Код-пароль (4 цифры)',
            style: TextStyle(color: s.textColor)),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          maxLength: 4,
          obscureText: true,
          style: TextStyle(color: s.textColor, fontSize: 22),
          decoration: InputDecoration(
            hintText: 'Например, 1234',
            hintStyle: TextStyle(color: s.subTextColor),
          ),
        ),
        actions: [
          if (s.passcode != null)
            TextButton(
              onPressed: () {
                s.updateAndSave(() {
                  s.passcode = null;
                  s.isAppLocked = false;
                });
                Navigator.pop(ctx);
              },
              child: const Text('Отключить',
                  style: TextStyle(color: Colors.redAccent)),
            ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: s.accentColor),
            onPressed: () {
              if (ctrl.text.length == 4) {
                s.updateAndSave(() {
                  s.passcode = ctrl.text;
                  s.isAppLocked = false;
                });
                Navigator.pop(ctx);
              }
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        final s = settings;
        return Scaffold(
          backgroundColor: s.bgColor,
          appBar: AppBar(
            backgroundColor: s.appBarColor,
            title: const Text('Конфиденциальность'),
          ),
          body: ListView(
            children: [
              ListTile(
                leading: Icon(Icons.pin_rounded, color: s.accentColor),
                title: Text('Код-пароль', style: TextStyle(color: s.textColor)),
                subtitle: Text(
                  s.passcode != null ? 'Включён' : 'Выключен',
                  style: TextStyle(color: s.subTextColor),
                ),
                onTap: () => _setPasscodeDialog(context),
              ),
              SwitchListTile(
                secondary: Icon(Icons.shield_outlined, color: s.accentColor),
                title: Text('Облачный пароль (2FA)',
                    style: TextStyle(color: s.textColor)),
                value: s.twoFactorEnabled,
                onChanged: (v) =>
                    s.updateAndSave(() => s.twoFactorEnabled = v),
              ),
              ListTile(
                leading:
                    Icon(Icons.visibility_outlined, color: s.accentColor),
                title: Text('Кто видит время захода',
                    style: TextStyle(color: s.textColor)),
                trailing: DropdownButton<String>(
                  dropdownColor: s.surfaceColor,
                  value: s.lastSeenPrivacy,
                  style: TextStyle(color: s.accentColor),
                  underline: const SizedBox(),
                  items: const [
                    DropdownMenuItem(value: 'Все', child: Text('Все')),
                    DropdownMenuItem(
                        value: 'Контакты', child: Text('Контакты')),
                    DropdownMenuItem(value: 'Никто', child: Text('Никто')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      s.updateAndSave(() => s.lastSeenPrivacy = v);
                    }
                  },
                ),
              ),
              ListTile(
                leading: Icon(Icons.email_outlined, color: s.accentColor),
                title: Text('Кто видит почту',
                    style: TextStyle(color: s.textColor)),
                trailing: DropdownButton<String>(
                  dropdownColor: s.surfaceColor,
                  value: s.emailPrivacy,
                  style: TextStyle(color: s.accentColor),
                  underline: const SizedBox(),
                  items: const [
                    DropdownMenuItem(value: 'Все', child: Text('Все')),
                    DropdownMenuItem(
                        value: 'Контакты', child: Text('Контакты')),
                    DropdownMenuItem(value: 'Никто', child: Text('Никто')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      s.updateAndSave(() => s.emailPrivacy = v);
                    }
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class DataStorageScreen extends StatelessWidget {
  final WostSettings settings;
  const DataStorageScreen({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        final s = settings;
        return Scaffold(
          backgroundColor: s.bgColor,
          appBar: AppBar(
            backgroundColor: s.appBarColor,
            title: const Text('Данные и память'),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: s.surfaceColor,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Text(
                      '${s.cacheSizeMb} МБ',
                      style: TextStyle(
                        color: s.accentColor,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('Занято кэшем Wost',
                        style: TextStyle(color: s.subTextColor)),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                            backgroundColor: s.accentColor),
                        onPressed: () {
                          s.updateAndSave(() => s.cacheSizeMb = 0.0);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Кэш очищен')),
                          );
                        },
                        child: const Text('Очистить кэш'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: Text('Автозагрузка по Wi-Fi',
                    style: TextStyle(color: s.textColor)),
                value: s.autoDownloadWifi,
                onChanged: (v) =>
                    s.updateAndSave(() => s.autoDownloadWifi = v),
              ),
              SwitchListTile(
                title: Text('Автозагрузка по мобильной сети',
                    style: TextStyle(color: s.textColor)),
                value: s.autoDownloadMobile,
                onChanged: (v) =>
                    s.updateAndSave(() => s.autoDownloadMobile = v),
              ),
              SwitchListTile(
                title: Text('Экономия трафика',
                    style: TextStyle(color: s.textColor)),
                value: s.dataSaver,
                onChanged: (v) => s.updateAndSave(() => s.dataSaver = v),
              ),
            ],
          ),
        );
      },
    );
  }
}
