import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const WostRoot());
}

// ==========================================
// МОДЕЛИ ДАННЫХ
// ==========================================

enum WostThemeType { darkBlue, dark, amoled, light }

enum ChatFolder { all, personal, channels, bots }

class ChatMessage {
  final String id;
  final String text;
  final bool isMe;
  final String time;
  final bool isRead;
  final String? replyToText;

  ChatMessage({
    required this.id,
    required this.text,
    required this.isMe,
    required this.time,
    this.isRead = true,
    this.replyToText,
  });
}

class ChatThread {
  final String id;
  String name;
  String username;
  String bio;
  final String avatarLetter;
  final List<Color> avatarGradient;
  bool isOnline;
  bool isPinned;
  bool isVerified;
  bool isMuted;
  int unreadCount;
  final ChatFolder folder;
  final List<ChatMessage> messages;

  ChatThread({
    required this.id,
    required this.name,
    required this.username,
    required this.bio,
    required this.avatarLetter,
    required this.avatarGradient,
    this.isOnline = false,
    this.isPinned = false,
    this.isVerified = false,
    this.isMuted = false,
    this.unreadCount = 0,
    required this.folder,
    required this.messages,
  });

  String get lastMessageText =>
      messages.isEmpty ? 'Нет сообщений' : messages.last.text;

  String get lastMessageTime => messages.isEmpty ? '' : messages.last.time;
}

// ==========================================
// СОСТОЯНИЕ И НАСТРОЙКИ WOST
// ==========================================

class WostState extends ChangeNotifier {
  // Профиль пользователя
  String userName = 'Создатель Wost';
  String userHandle = '@founder';
  String userBio = 'Строю лучший мессенджер будущего.';
  String userPhone = '+7 (999) 000-00-01';

  // Оформление
  WostThemeType themeType = WostThemeType.darkBlue;
  Color accentColor = const Color(0xFF3390EC);
  double fontSize = 15.0;
  double bubbleRadius = 18.0;
  int wallpaperIndex = 0;

  // Уведомления
  bool notificationsEnabled = true;
  bool soundEnabled = true;
  bool vibrationEnabled = true;
  bool showMessagePreview = true;

  // Конфиденциальность
  String lastSeenPrivacy = 'Все';
  bool twoFactorEnabled = false;
  String? passcode;
  bool isAppLocked = false;

  // Данные и память
  bool autoDownloadWifi = true;
  bool autoDownloadMobile = false;
  double cacheSizeMb = 48.6;

  // Палитра акцентов
  final List<Color> accentPalette = const [
    Color(0xFF3390EC), // Синий Wost
    Color(0xFF8B5CF6), // Неоновый фиолетовый
    Color(0xFF10B981), // Изумрудный
    Color(0xFFEC4899), // Розовый
    Color(0xFFF59E0B), // Янтарный
    Color(0xFFEF4444), // Алый
  ];

  // Обои чата
  final List<String> wallpaperNames = const [
    'Стандарт',
    'Глубокий космос',
    'Северное сияние',
    'Ночной закат',
    'Неон',
  ];

  // Демо-чаты
  late List<ChatThread> chats;

  WostState() {
    chats = [
      ChatThread(
        id: 'saved',
        name: 'Избранное',
        username: '@saved',
        bio: 'Твоё личное облачное хранилище заметок и идей.',
        avatarLetter: '★',
        avatarGradient: const [Color(0xFF3390EC), Color(0xFF1D4ED8)],
        isPinned: true,
        folder: ChatFolder.personal,
        messages: [
          ChatMessage(
            id: 's1',
            text: 'Идея для Wost v0.2: подключить реальный сервер и регистрацию!',
            isMe: true,
            time: '01:10',
          ),
        ],
      ),
      ChatThread(
        id: 'wost_news',
        name: 'Wost Official',
        username: '@wost_official',
        bio: 'Официальный канал обновлений мессенджера Wost.',
        avatarLetter: 'W',
        avatarGradient: const [Color(0xFF6366F1), Color(0xFF3B82F6)],
        isPinned: true,
        isVerified: true,
        unreadCount: 2,
        folder: ChatFolder.channels,
        messages: [
          ChatMessage(
            id: 'w1',
            text: 'Добро пожаловать в Wost v0.1 Alpha! 🚀',
            isMe: false,
            time: '00:45',
          ),
          ChatMessage(
            id: 'w2',
            text: 'Загляни в Настройки → Оформление: там уже работают темы, цвета, обои и размер шрифта.',
            isMe: false,
            time: '01:02',
          ),
        ],
      ),
      ChatThread(
        id: 'friday_bot',
        name: 'Пятница AI',
        username: '@friday_bot',
        bio: 'Твой встроенный ассистент-прототип внутри Wost.',
        avatarLetter: 'П',
        avatarGradient: const [Color(0xFF06B6D4), Color(0xFF3B82F6)],
        isOnline: true,
        isVerified: true,
        unreadCount: 1,
        folder: ChatFolder.bots,
        messages: [
          ChatMessage(
            id: 'f1',
            text: 'Все системы Wost в норме, сэр. Напиши мне что-нибудь, проверим работу чата!',
            isMe: false,
            time: '01:25',
          ),
        ],
      ),
      ChatThread(
        id: 'design_chat',
        name: 'Дизайнер интерфейса',
        username: '@ui_master',
        bio: 'UI/UX и анимации',
        avatarLetter: 'Д',
        avatarGradient: const [Color(0xFFEC4899), Color(0xFFF43F5E)],
        isOnline: true,
        folder: ChatFolder.personal,
        messages: [
          ChatMessage(
            id: 'd1',
            text: 'Попробуй свайпнуть или зажать любое сообщение — появятся ответ, копирование и удаление.',
            isMe: false,
            time: 'Вчера',
          ),
        ],
      ),
      ChatThread(
        id: 'tech_channel',
        name: 'Код и Железо',
        username: '@tech_ru',
        bio: 'Новости разработки и мобильных технологий.',
        avatarLetter: 'К',
        avatarGradient: const [Color(0xFF10B981), Color(0xFF059669)],
        isMuted: true,
        folder: ChatFolder.channels,
        messages: [
          ChatMessage(
            id: 't1',
            text: 'Сборка Android-приложений прямо со смартфона через GitHub Actions — имба.',
            isMe: false,
            time: 'Вчера',
          ),
        ],
      ),
    ];
  }

  // Цвета текущей темы
  bool get isLight => themeType == WostThemeType.light;

  Color get bgColor {
    switch (themeType) {
      case WostThemeType.darkBlue:
        return const Color(0xFF17212B);
      case WostThemeType.dark:
        return const Color(0xFF18181B);
      case WostThemeType.amoled:
        return const Color(0xFF000000);
      case WostThemeType.light:
        return const Color(0xFFFFFFFF);
    }
  }

  Color get appBarColor {
    switch (themeType) {
      case WostThemeType.darkBlue:
        return const Color(0xFF232E3C);
      case WostThemeType.dark:
        return const Color(0xFF222226);
      case WostThemeType.amoled:
        return const Color(0xFF0E0E10);
      case WostThemeType.light:
        return accentColor;
    }
  }

  Color get surfaceColor {
    switch (themeType) {
      case WostThemeType.darkBlue:
        return const Color(0xFF1E2936);
      case WostThemeType.dark:
        return const Color(0xFF242429);
      case WostThemeType.amoled:
        return const Color(0xFF121215);
      case WostThemeType.light:
        return const Color(0xFFF3F4F6);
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

  Color get textColor => isLight ? const Color(0xFF111827) : const Color(0xFFF3F4F6);

  Color get subTextColor =>
      isLight ? const Color(0xFF6B7280) : const Color(0xFF8B9BB0);

  Color get dividerColor =>
      isLight ? const Color(0xFFE5E7EB) : const Color(0xFF232F3D);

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

  // Методы управления
  void setTheme(WostThemeType type) {
    themeType = type;
    notifyListeners();
  }

  void toggleQuickTheme() {
    themeType = isLight ? WostThemeType.darkBlue : WostThemeType.light;
    notifyListeners();
  }

  void setAccent(Color color) {
    accentColor = color;
    notifyListeners();
  }

  void setFontSize(double val) {
    fontSize = val;
    notifyListeners();
  }

  void setBubbleRadius(double val) {
    bubbleRadius = val;
    notifyListeners();
  }

  void setWallpaper(int index) {
    wallpaperIndex = index;
    notifyListeners();
  }

  void updateProfile(String name, String handle, String bio) {
    userName = name.trim().isEmpty ? userName : name.trim();
    userHandle = handle.trim().isEmpty
        ? userHandle
        : (handle.startsWith('@') ? handle.trim() : '@${handle.trim()}');
    userBio = bio.trim();
    notifyListeners();
  }

  void setPasscode(String? code) {
    passcode = code;
    isAppLocked = false;
    notifyListeners();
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

  void clearCache() {
    cacheSizeMb = 0.0;
    notifyListeners();
  }

  String _currentTime() {
    final now = DateTime.now();
    final h = now.hour.toString().padLeft(2, '0');
    final m = now.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  void markRead(ChatThread chat) {
    if (chat.unreadCount > 0) {
      chat.unreadCount = 0;
      notifyListeners();
    }
  }

  void sendMessage(ChatThread chat, String text, {String? replyTo}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    chat.messages.add(
      ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        text: trimmed,
        isMe: true,
        time: _currentTime(),
        replyToText: replyTo,
      ),
    );
    cacheSizeMb = double.parse((cacheSizeMb + 0.1).toStringAsFixed(1));
    notifyListeners();
  }

  void addIncomingMessage(ChatThread chat, String text) {
    chat.messages.add(
      ChatMessage(
        id: 'in_${DateTime.now().millisecondsSinceEpoch}',
        text: text,
        isMe: false,
        time: _currentTime(),
      ),
    );
    notifyListeners();
  }

  void deleteMessage(ChatThread chat, String messageId) {
    chat.messages.removeWhere((m) => m.id == messageId);
    notifyListeners();
  }

  void clearChatHistory(ChatThread chat) {
    chat.messages.clear();
    notifyListeners();
  }

  void toggleMute(ChatThread chat) {
    chat.isMuted = !chat.isMuted;
    notifyListeners();
  }

  void togglePin(ChatThread chat) {
    chat.isPinned = !chat.isPinned;
    notifyListeners();
  }

  void createNewChat(String name, ChatFolder folder) {
    final cleanName = name.trim();
    if (cleanName.isEmpty) return;
    final letter = cleanName.characters.first.toUpperCase();
    final gradients = [
      const [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
      const [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
      const [Color(0xFF10B981), Color(0xFF047857)],
      const [Color(0xFFF59E0B), Color(0xFFD97706)],
      const [Color(0xFFEC4899), Color(0xFFBE185D)],
    ];
    final grad = gradients[chats.length % gradients.length];
    chats.insert(
      0,
      ChatThread(
        id: 'chat_${DateTime.now().millisecondsSinceEpoch}',
        name: cleanName,
        username: '@${cleanName.toLowerCase().replaceAll(' ', '_')}',
        bio: 'Новый чат в Wost',
        avatarLetter: letter,
        avatarGradient: grad,
        isOnline: true,
        folder: folder,
        messages: [
          ChatMessage(
            id: 'init_${DateTime.now().millisecondsSinceEpoch}',
            text: 'Чат «$cleanName» создан. Начни общение!',
            isMe: false,
            time: _currentTime(),
          ),
        ],
      ),
    );
    notifyListeners();
  }
}

// ==========================================
// КОРЕНЬ ПРИЛОЖЕНИЯ
// ==========================================

class WostRoot extends StatefulWidget {
  const WostRoot({super.key});

  @override
  State<WostRoot> createState() => _WostRootState();
}

class _WostRootState extends State<WostRoot> {
  final WostState state = WostState();

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final brightness = state.isLight ? Brightness.light : Brightness.dark;
        return MaterialApp(
          title: 'Wost',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            brightness: brightness,
            scaffoldBackgroundColor: state.bgColor,
            colorScheme: ColorScheme.fromSeed(
              seedColor: state.accentColor,
              brightness: brightness,
            ),
            appBarTheme: AppBarTheme(
              backgroundColor: state.appBarColor,
              foregroundColor: Colors.white,
              elevation: 0,
            ),
          ),
          home: state.isAppLocked
              ? PasscodeLockScreen(state: state)
              : HomeScreen(state: state),
        );
      },
    );
  }
}

// ==========================================
// ЭКРАН БЛОКИРОВКИ КОД-ПАРОЛЕМ
// ==========================================

class PasscodeLockScreen extends StatefulWidget {
  final WostState state;
  const PasscodeLockScreen({super.key, required this.state});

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
    if (entered.length == 4) {
      if (!widget.state.unlockApp(entered)) {
        setState(() {
          error = true;
          entered = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    return Scaffold(
      backgroundColor: s.bgColor,
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock_rounded, size: 48, color: s.accentColor),
            const SizedBox(height: 16),
            Text(
              'Введите код-пароль Wost',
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
                final filled = i < entered.length;
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: filled
                        ? s.accentColor
                        : s.subTextColor.withAlpha(60),
                  ),
                );
              }),
            ),
            if (error) ...[
              const SizedBox(height: 12),
              const Text(
                'Неверный код-пароль',
                style: TextStyle(color: Colors.redAccent),
              ),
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
                  if (key.isEmpty) {
                    return const SizedBox(width: 84, height: 72);
                  }
                  return Padding(
                    padding: const EdgeInsets.all(8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(36),
                      onTap: () {
                        if (key == '⌫') {
                          if (entered.isNotEmpty) {
                            setState(() =>
                                entered = entered.substring(0, entered.length - 1));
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

// ==========================================
// ГЛАВНЫЙ ЭКРАН (СПИСОК ЧАТОВ)
// ==========================================

class HomeScreen extends StatefulWidget {
  final WostState state;
  const HomeScreen({super.key, required this.state});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  ChatFolder selectedFolder = ChatFolder.all;
  bool isSearching = false;
  String searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<ChatThread> get _filteredChats {
    final list = widget.state.chats.where((chat) {
      final folderMatch =
          selectedFolder == ChatFolder.all || chat.folder == selectedFolder;
      final queryMatch = searchQuery.isEmpty ||
          chat.name.toLowerCase().contains(searchQuery.toLowerCase()) ||
          chat.lastMessageText.toLowerCase().contains(searchQuery.toLowerCase());
      return folderMatch && queryMatch;
    }).toList();

    list.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return 0;
    });
    return list;
  }

  void _openNewChatDialog() {
    final nameCtrl = TextEditingController();
    ChatFolder folder = ChatFolder.personal;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: widget.state.surfaceColor,
          title: Text('Новый чат', style: TextStyle(color: widget.state.textColor)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                style: TextStyle(color: widget.state.textColor),
                decoration: InputDecoration(
                  hintText: 'Имя контакта или канала',
                  hintStyle: TextStyle(color: widget.state.subTextColor),
                  filled: true,
                  fillColor: widget.state.bgColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _folderChoiceChip('Личный', ChatFolder.personal, folder, (f) {
                    setModalState(() => folder = f);
                  }),
                  const SizedBox(width: 8),
                  _folderChoiceChip('Канал', ChatFolder.channels, folder, (f) {
                    setModalState(() => folder = f);
                  }),
                  const SizedBox(width: 8),
                  _folderChoiceChip('Бот', ChatFolder.bots, folder, (f) {
                    setModalState(() => folder = f);
                  }),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Отмена'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: widget.state.accentColor),
              onPressed: () {
                if (nameCtrl.text.trim().isNotEmpty) {
                  widget.state.createNewChat(nameCtrl.text, folder);
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Создать'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _folderChoiceChip(
    String label,
    ChatFolder value,
    ChatFolder current,
    ValueChanged<ChatFolder> onPick,
  ) {
    final active = value == current;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => onPick(value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active
                ? widget.state.accentColor
                : widget.state.bgColor,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? Colors.white : widget.state.subTextColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final chats = _filteredChats;

    return Scaffold(
      backgroundColor: s.bgColor,
      drawer: _buildDrawer(context, s),
      appBar: AppBar(
        backgroundColor: s.appBarColor,
        title: isSearching
            ? TextField(
                controller: _searchCtrl,
                autofocus: true,
                style: const TextStyle(color: Colors.white, fontSize: 17),
                decoration: const InputDecoration(
                  hintText: 'Поиск в Wost...',
                  hintStyle: TextStyle(color: Colors.white70),
                  border: InputBorder.none,
                ),
                onChanged: (v) => setState(() => searchQuery = v),
              )
            : const Text(
                'Wost',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                  letterSpacing: 0.4,
                ),
              ),
        actions: [
          if (s.passcode != null && !isSearching)
            IconButton(
              icon: const Icon(Icons.lock_open_rounded),
              tooltip: 'Заблокировать',
              onPressed: s.lockApp,
            ),
          IconButton(
            icon: Icon(isSearching ? Icons.close : Icons.search_rounded),
            onPressed: () {
              setState(() {
                isSearching = !isSearching;
                if (!isSearching) {
                  searchQuery = '';
                  _searchCtrl.clear();
                }
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Папки как в Telegram
          Container(
            height: 46,
            color: s.appBarColor,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                _buildFolderTab('Все чаты', ChatFolder.all),
                _buildFolderTab('Личные', ChatFolder.personal),
                _buildFolderTab('Каналы', ChatFolder.channels),
                _buildFolderTab('Боты', ChatFolder.bots),
              ],
            ),
          ),
          // Список чатов
          Expanded(
            child: chats.isEmpty
                ? Center(
                    child: Text(
                      'Чаты не найдены',
                      style: TextStyle(color: s.subTextColor, fontSize: 16),
                    ),
                  )
                : ListView.separated(
                    itemCount: chats.length,
                    separatorBuilder: (_, __) => Divider(
                      height: 1,
                      indent: 78,
                      color: s.dividerColor,
                    ),
                    itemBuilder: (context, index) {
                      final chat = chats[index];
                      return _buildChatTile(context, s, chat);
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: s.accentColor,
        foregroundColor: Colors.white,
        onPressed: _openNewChatDialog,
        child: const Icon(Icons.edit_rounded),
      ),
    );
  }

  Widget _buildFolderTab(String label, ChatFolder folder) {
    final active = selectedFolder == folder;
    return GestureDetector(
      onTap: () => setState(() => selectedFolder = folder),
      child: Container(
        margin: const EdgeInsets.only(right: 18),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: active ? Colors.white : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.white : Colors.white70,
            fontWeight: active ? FontWeight.bold : FontWeight.w500,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildChatTile(BuildContext context, WostState s, ChatThread chat) {
    return InkWell(
      onTap: () {
        s.markRead(chat);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChatScreen(state: s, chat: chat),
          ),
        );
      },
      onLongPress: () {
        showModalBottomSheet(
          context: context,
          backgroundColor: s.surfaceColor,
          builder: (ctx) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: Icon(Icons.push_pin_outlined, color: s.textColor),
                  title: Text(
                    chat.isPinned ? 'Открепить' : 'Закрепить',
                    style: TextStyle(color: s.textColor),
                  ),
                  onTap: () {
                    s.togglePin(chat);
                    Navigator.pop(ctx);
                  },
                ),
                ListTile(
                  leading: Icon(
                    chat.isMuted
                        ? Icons.notifications_active_outlined
                        : Icons.notifications_off_outlined,
                    color: s.textColor,
                  ),
                  title: Text(
                    chat.isMuted ? 'Включить звук' : 'Отключить звук',
                    style: TextStyle(color: s.textColor),
                  ),
                  onTap: () {
                    s.toggleMute(chat);
                    Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            // Аватар с индикатором онлайна
            Stack(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: chat.avatarGradient,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    chat.avatarLetter,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (chat.isOnline)
                  Positioned(
                    right: 2,
                    bottom: 2,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: const Color(0xFF22C55E),
                        shape: BoxShape.circle,
                        border: Border.all(color: s.bgColor, width: 2.2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            // Информация о чате
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          chat.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: s.textColor,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (chat.isVerified) ...[
                        const SizedBox(width: 4),
                        Icon(Icons.verified_rounded,
                            size: 17, color: s.accentColor),
                      ],
                      if (chat.isMuted) ...[
                        const SizedBox(width: 4),
                        Icon(Icons.volume_off_rounded,
                            size: 15, color: s.subTextColor),
                      ],
                      const Spacer(),
                      Text(
                        chat.lastMessageTime,
                        style: TextStyle(color: s.subTextColor, fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          chat.lastMessageText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: s.subTextColor, fontSize: 14),
                        ),
                      ),
                      if (chat.unreadCount > 0)
                        Container(
                          margin: const EdgeInsets.only(left: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: chat.isMuted ? s.subTextColor : s.accentColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${chat.unreadCount}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      else if (chat.isPinned)
                        Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: Icon(Icons.push_pin_rounded,
                              size: 16, color: s.subTextColor),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Боковое меню в стиле Telegram
  Widget _buildDrawer(BuildContext context, WostState s) {
    return Drawer(
      backgroundColor: s.bgColor,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(18, 48, 16, 18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  s.accentColor.withAlpha(220),
                  s.appBarColor,
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.white.withAlpha(45),
                      child: Text(
                        s.userName.characters.first.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        s.isLight
                            ? Icons.dark_mode_rounded
                            : Icons.light_mode_rounded,
                        color: Colors.white,
                      ),
                      onPressed: s.toggleQuickTheme,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  s.userName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${s.userHandle} • ${s.userPhone}',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                _drawerItem(
                  s,
                  Icons.bookmark_border_rounded,
                  'Избранное',
                  () {
                    Navigator.pop(context);
                    final saved = s.chats.firstWhere((c) => c.id == 'saved');
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChatScreen(state: s, chat: saved),
                      ),
                    );
                  },
                ),
                _drawerItem(
                  s,
                  Icons.group_add_outlined,
                  'Создать чат / канал',
                  () {
                    Navigator.pop(context);
                    _openNewChatDialog();
                  },
                ),
                _drawerItem(
                  s,
                  Icons.palette_outlined,
                  'Оформление',
                  () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AppearanceScreen(state: s),
                      ),
                    );
                  },
                ),
                _drawerItem(
                  s,
                  Icons.settings_outlined,
                  'Настройки',
                  () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SettingsScreen(state: s),
                      ),
                    );
                  },
                ),
                Divider(color: s.dividerColor),
                _drawerItem(
                  s,
                  Icons.info_outline_rounded,
                  'О мессенджере Wost',
                  () {
                    Navigator.pop(context);
                    showAboutDialog(
                      context: context,
                      applicationName: 'Wost',
                      applicationVersion: 'v0.1.0 Alpha',
                      applicationLegalese: 'Сырой прототип нового мессенджера.',
                    );
                  },
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Text(
              'Wost Messenger • v0.1 Alpha',
              style: TextStyle(color: s.subTextColor, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _drawerItem(
      WostState s, IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: s.subTextColor),
      title: Text(
        title,
        style: TextStyle(
          color: s.textColor,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: onTap,
    );
  }
}

// ==========================================
// ЭКРАН ЧАТА
// ==========================================

class ChatScreen extends StatefulWidget {
  final WostState state;
  final ChatThread chat;
  const ChatScreen({super.key, required this.state, required this.chat});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  bool isTypingResponse = false;
  bool showEmojiPanel = false;
  String? replyingTo;

  final List<String> _emojis = const [
    '😀', '😂', '🔥', '❤️', '👍', '😎', '🚀', '✨',
    '🤯', '👀', '💯', '⚡', '🎉', '🙏', '🤝', '👑',
  ];

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent + 80,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _handleSend([String? customText]) {
    final text = customText ?? _inputCtrl.text;
    if (text.trim().isEmpty) return;

    widget.state.sendMessage(widget.chat, text, replyTo: replyingTo);
    if (customText == null) _inputCtrl.clear();
    setState(() => replyingTo = null);
    _scrollToBottom();

    // Симуляция ответа в чате с ботом или контактом (кроме Избранного и каналов)
    if (widget.chat.id != 'saved' &&
        widget.chat.folder != ChatFolder.channels) {
      setState(() => isTypingResponse = true);
      Timer(const Duration(milliseconds: 950), () {
        if (!mounted) return;
        setState(() => isTypingResponse = false);
        final reply = _generateDemoReply(text);
        widget.state.addIncomingMessage(widget.chat, reply);
        _scrollToBottom();
      });
    }
  }

  String _generateDemoReply(String userMsg) {
    final low = userMsg.toLowerCase();
    if (widget.chat.id == 'friday_bot') {
      if (low.contains('привет') || low.contains('здаров')) {
        return 'Привет, сэр! Системы Wost работают стабильно.';
      }
      if (low.contains('как дела')) {
        return 'В полной боевой готовности. Готова тестировать новые фичи Wost!';
      }
      return 'Принято: «$userMsg». Когда подключим бэкенд, ответы станут настоящими.';
    }
    return 'Сообщение доставлено! Выглядит отлично 🔥';
  }

  void _showAttachmentsSheet() {
    final s = widget.state;
    showModalBottomSheet(
      context: context,
      backgroundColor: s.surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _attachOption(Icons.photo_rounded, 'Галерея', Colors.blue, () {
                Navigator.pop(ctx);
                _handleSend('📷 [Фотография]');
              }),
              _attachOption(Icons.insert_drive_file_rounded, 'Файл', Colors.purple, () {
                Navigator.pop(ctx);
                _handleSend('📎 [Документ.pdf]');
              }),
              _attachOption(Icons.location_on_rounded, 'Локация', Colors.green, () {
                Navigator.pop(ctx);
                _handleSend('📍 [Геопозиция отправлена]');
              }),
              _attachOption(Icons.poll_rounded, 'Опрос', Colors.orange, () {
                Navigator.pop(ctx);
                _handleSend('📊 [Опрос: Как вам Wost?]');
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _attachOption(
      IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: color,
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(height: 8),
          Text(label,
              style: TextStyle(color: widget.state.textColor, fontSize: 12)),
        ],
      ),
    );
  }

  void _showMockCall() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF111827),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            CircleAvatar(
              radius: 38,
              backgroundColor: widget.state.accentColor,
              child: Text(
                widget.chat.avatarLetter,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              widget.chat.name,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'Соединение Wost Call...',
              style: TextStyle(color: Colors.white60),
            ),
            const SizedBox(height: 28),
            FloatingActionButton(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              onPressed: () => Navigator.pop(ctx),
              child: const Icon(Icons.call_end_rounded),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final chat = widget.chat;

    return AnimatedBuilder(
      animation: s,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            backgroundColor: s.appBarColor,
            titleSpacing: 0,
            title: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: chat.avatarGradient),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    chat.avatarLetter,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 17),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              chat.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w600),
                            ),
                          ),
                          if (chat.isVerified) ...[
                            const SizedBox(width: 4),
                            const Icon(Icons.verified_rounded,
                                size: 15, color: Colors.white),
                          ],
                        ],
                      ),
                      Text(
                        isTypingResponse
                            ? 'печатает...'
                            : (chat.isOnline
                                ? 'в сети'
                                : (chat.folder == ChatFolder.channels
                                    ? 'канал'
                                    : 'был(а) недавно')),
                        style: const TextStyle(
                            fontSize: 12, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.call_rounded),
                onPressed: _showMockCall,
              ),
              PopupMenuButton<String>(
                color: s.surfaceColor,
                onSelected: (value) {
                  if (value == 'clear') s.clearChatHistory(chat);
                  if (value == 'mute') s.toggleMute(chat);
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'mute',
                    child: Text(
                      chat.isMuted ? 'Включить уведомления' : 'Отключить звук',
                      style: TextStyle(color: s.textColor),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'clear',
                    child: Text('Очистить историю',
                        style: TextStyle(color: s.textColor)),
                  ),
                ],
              ),
            ],
          ),
          body: Container(
            decoration: s.getChatBackgroundDecoration(),
            child: Column(
              children: [
                // Сообщения
                Expanded(
                  child: ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 12),
                    itemCount: chat.messages.length,
                    itemBuilder: (context, index) {
                      final msg = chat.messages[index];
                      return _buildMessageBubble(s, chat, msg);
                    },
                  ),
                ),
                // Плашка ответа
                if (replyingTo != null)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    color: s.surfaceColor,
                    child: Row(
                      children: [
                        Icon(Icons.reply_rounded,
                            color: s.accentColor, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            replyingTo!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: s.textColor, fontSize: 13),
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.close,
                              size: 18, color: s.subTextColor),
                          onPressed: () => setState(() => replyingTo = null),
                        ),
                      ],
                    ),
                  ),
                // Панель ввода
                Container(
                  color: s.bgColor,
                  padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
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
                            style: TextStyle(
                                color: s.textColor, fontSize: s.fontSize),
                            minLines: 1,
                            maxLines: 4,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              hintText: 'Сообщение...',
                              hintStyle: TextStyle(color: s.subTextColor),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 8),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.attach_file_rounded,
                              color: s.subTextColor),
                          onPressed: _showAttachmentsSheet,
                        ),
                        GestureDetector(
                          onTap: () {
                            if (_inputCtrl.text.trim().isNotEmpty) {
                              _handleSend();
                            } else {
                              _handleSend('🎤 [Голосовое сообщение 0:04]');
                            }
                          },
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: s.accentColor,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              _inputCtrl.text.trim().isNotEmpty
                                  ? Icons.send_rounded
                                  : Icons.mic_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Панель эмодзи
                if (showEmojiPanel)
                  Container(
                    height: 180,
                    color: s.surfaceColor,
                    padding: const EdgeInsets.all(10),
                    child: GridView.builder(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 8,
                      ),
                      itemCount: _emojis.length,
                      itemBuilder: (_, i) => GestureDetector(
                        onTap: () {
                          _inputCtrl.text += _emojis[i];
                          setState(() {});
                        },
                        child: Center(
                          child: Text(_emojis[i],
                              style: const TextStyle(fontSize: 26)),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMessageBubble(WostState s, ChatThread chat, ChatMessage msg) {
    final r = s.bubbleRadius;
    final bubbleColor = msg.isMe ? s.accentColor : s.incomingBubbleColor;
    final msgTextColor = msg.isMe ? Colors.white : s.textColor;
    final metaColor =
        msg.isMe ? Colors.white70 : s.subTextColor;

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
                    setState(() => replyingTo = msg.text);
                  },
                ),
                ListTile(
                  leading: Icon(Icons.copy_rounded, color: s.textColor),
                  title: Text('Скопировать',
                      style: TextStyle(color: s.textColor)),
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: msg.text));
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Скопировано в буфер')),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete_outline_rounded,
                      color: Colors.redAccent),
                  title: const Text('Удалить',
                      style: TextStyle(color: Colors.redAccent)),
                  onTap: () {
                    s.deleteMessage(chat, msg.id);
                    Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          ),
        );
      },
      child: Align(
        alignment: msg.isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.78,
          ),
          margin: const EdgeInsets.symmetric(vertical: 3),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(r),
              topRight: Radius.circular(r),
              bottomLeft: Radius.circular(msg.isMe ? r : 4),
              bottomRight: Radius.circular(msg.isMe ? 4 : r),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (msg.replyToText != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.only(left: 8, top: 2, bottom: 2),
                  decoration: BoxDecoration(
                    border: Border(
                      left: BorderSide(
                        color: msg.isMe ? Colors.white : s.accentColor,
                        width: 2.5,
                      ),
                    ),
                  ),
                  child: Text(
                    msg.replyToText!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: msg.isMe ? Colors.white70 : s.subTextColor,
                      fontSize: 12,
                    ),
                  ),
                ),
              Text(
                msg.text,
                style: TextStyle(
                  color: msgTextColor,
                  fontSize: s.fontSize,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    msg.time,
                    style: TextStyle(color: metaColor, fontSize: 11),
                  ),
                  if (msg.isMe) ...[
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
// ГЛАВНЫЙ ЭКРАН НАСТРОЕК
// ==========================================

class SettingsScreen extends StatelessWidget {
  final WostState state;
  const SettingsScreen({super.key, required this.state});

  void _editProfileDialog(BuildContext context) {
    final nameCtrl = TextEditingController(text: state.userName);
    final handleCtrl = TextEditingController(text: state.userHandle);
    final bioCtrl = TextEditingController(text: state.userBio);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: state.surfaceColor,
        title: Text('Изменить профиль',
            style: TextStyle(color: state.textColor)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _field(nameCtrl, 'Имя'),
            const SizedBox(height: 10),
            _field(handleCtrl, 'Юзернейм (@name)'),
            const SizedBox(height: 10),
            _field(bioCtrl, 'О себе'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отмена'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: state.accentColor),
            onPressed: () {
              state.updateProfile(nameCtrl.text, handleCtrl.text, bioCtrl.text);
              Navigator.pop(ctx);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String label) {
    return TextField(
      controller: ctrl,
      style: TextStyle(color: state.textColor),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: state.subTextColor),
        filled: true,
        fillColor: state.bgColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final s = state;
        return Scaffold(
          backgroundColor: s.bgColor,
          appBar: AppBar(
            backgroundColor: s.appBarColor,
            title: const Text('Настройки'),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_rounded),
                onPressed: () => _editProfileDialog(context),
              ),
            ],
          ),
          body: ListView(
            children: [
              // Шапка профиля
              Container(
                padding: const EdgeInsets.all(20),
                color: s.surfaceColor,
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: s.accentColor,
                      child: Text(
                        s.userName.characters.first.toUpperCase(),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.userName,
                            style: TextStyle(
                              color: s.textColor,
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${s.userHandle} • в сети',
                            style: TextStyle(color: s.accentColor, fontSize: 13),
                          ),
                          if (s.userBio.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              s.userBio,
                              style:
                                  TextStyle(color: s.subTextColor, fontSize: 13),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              _settingsSectionTitle(s, 'ОСНОВНЫЕ'),
              _settingsTile(
                s,
                Icons.palette_rounded,
                const Color(0xFF8B5CF6),
                'Оформление',
                'Темы, цвета акцентов, обои и шрифт',
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => AppearanceScreen(state: s)),
                ),
              ),
              _settingsTile(
                s,
                Icons.notifications_rounded,
                const Color(0xFFEF4444),
                'Уведомления и звуки',
                s.notificationsEnabled ? 'Включены' : 'Выключены',
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => NotificationsScreen(state: s)),
                ),
              ),
              _settingsTile(
                s,
                Icons.lock_rounded,
                const Color(0xFF10B981),
                'Конфиденциальность',
                s.passcode != null
                    ? 'Код-пароль активен'
                    : 'Безопасность и сеансы',
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => PrivacyScreen(state: s)),
                ),
              ),
              _settingsTile(
                s,
                Icons.storage_rounded,
                const Color(0xFF3B82F6),
                'Данные и память',
                'Кэш: ${s.cacheSizeMb} МБ',
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => DataStorageScreen(state: s)),
                ),
              ),
              const SizedBox(height: 10),
              _settingsSectionTitle(s, 'СИСТЕМА'),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: s.accentColor.withAlpha(40),
                  child: Icon(Icons.bolt_rounded, color: s.accentColor),
                ),
                title: Text('Версия Wost', style: TextStyle(color: s.textColor)),
                subtitle: Text('v0.1.0 Alpha (Flutter Native)',
                    style: TextStyle(color: s.subTextColor)),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _settingsSectionTitle(WostState s, String text) {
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

  Widget _settingsTile(
    WostState s,
    IconData icon,
    Color iconBg,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return ListTile(
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: iconBg,
          borderRadius: BorderRadius.circular(10),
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
// ОФОРМЛЕНИЕ (С ЖИВЫМ ПРЕДПРОСМОТРОМ КАК В ТГ)
// ==========================================

class AppearanceScreen extends StatelessWidget {
  final WostState state;
  const AppearanceScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final s = state;
        return Scaffold(
          backgroundColor: s.bgColor,
          appBar: AppBar(
            backgroundColor: s.appBarColor,
            title: const Text('Оформление'),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Живой предпросмотр чата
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
                            'Привет! Как тебе новый стиль Wost?',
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
                            'Огонь! Настраивается всё 🔥',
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

              // Темы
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
                  _themeCard(
                      s, 'Светлая', WostThemeType.light, const Color(0xFFE5E7EB)),
                ],
              ),
              const SizedBox(height: 22),

              // Цвет акцента
              Text('Цвет акцента',
                  style: TextStyle(
                      color: s.accentColor, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: s.accentPalette.map((color) {
                  final selected = s.accentColor.value == color.value;
                  return GestureDetector(
                    onTap: () => s.setAccent(color),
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
                }).toList(),
              ),
              const SizedBox(height: 22),

              // Обои чата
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
                        color: active ? Colors.white : s.textColor,
                      ),
                      backgroundColor: s.surfaceColor,
                      onSelected: (_) => s.setWallpaper(i),
                    );
                  },
                ),
              ),
              const SizedBox(height: 22),

              // Размер текста
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Размер текста сообщений',
                      style: TextStyle(color: s.textColor)),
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
                onChanged: s.setFontSize,
              ),

              // Скругление углов
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Скругление углов сообщений',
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
                onChanged: s.setBubbleRadius,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _themeCard(
      WostState s, String name, WostThemeType type, Color previewColor) {
    final active = s.themeType == type;
    return Expanded(
      child: GestureDetector(
        onTap: () => s.setTheme(type),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: previewColor,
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

// ==========================================
// УВЕДОМЛЕНИЯ
// ==========================================

class NotificationsScreen extends StatelessWidget {
  final WostState state;
  const NotificationsScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final s = state;
        return Scaffold(
          backgroundColor: s.bgColor,
          appBar: AppBar(
            backgroundColor: s.appBarColor,
            title: const Text('Уведомления и звуки'),
          ),
          body: ListView(
            children: [
              SwitchListTile(
                activeColor: s.accentColor,
                title: Text('Уведомления Wost',
                    style: TextStyle(color: s.textColor)),
                subtitle: Text('Входящие сообщения и упоминания',
                    style: TextStyle(color: s.subTextColor)),
                value: s.notificationsEnabled,
                onChanged: (v) {
                  s.notificationsEnabled = v;
                  s.notifyListeners();
                },
              ),
              SwitchListTile(
                activeColor: s.accentColor,
                title: Text('Звук в приложении',
                    style: TextStyle(color: s.textColor)),
                value: s.soundEnabled,
                onChanged: (v) {
                  s.soundEnabled = v;
                  s.notifyListeners();
                },
              ),
              SwitchListTile(
                activeColor: s.accentColor,
                title: Text('Вибрация', style: TextStyle(color: s.textColor)),
                value: s.vibrationEnabled,
                onChanged: (v) {
                  s.vibrationEnabled = v;
                  s.notifyListeners();
                },
              ),
              SwitchListTile(
                activeColor: s.accentColor,
                title: Text('Показывать текст сообщения',
                    style: TextStyle(color: s.textColor)),
                value: s.showMessagePreview,
                onChanged: (v) {
                  s.showMessagePreview = v;
                  s.notifyListeners();
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

// ==========================================
// КОНФИДЕНЦИАЛЬНОСТЬ И БЕЗОПАСНОСТЬ
// ==========================================

class PrivacyScreen extends StatelessWidget {
  final WostState state;
  const PrivacyScreen({super.key, required this.state});

  void _setPasscodeDialog(BuildContext context) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: state.surfaceColor,
        title: Text('Код-пароль (4 цифры)',
            style: TextStyle(color: state.textColor)),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          maxLength: 4,
          obscureText: true,
          style: TextStyle(color: state.textColor, fontSize: 22),
          decoration: InputDecoration(
            hintText: 'Например, 1234',
            hintStyle: TextStyle(color: state.subTextColor),
          ),
        ),
        actions: [
          if (state.passcode != null)
            TextButton(
              onPressed: () {
                state.setPasscode(null);
                Navigator.pop(ctx);
              },
              child: const Text('Отключить',
                  style: TextStyle(color: Colors.redAccent)),
            ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: state.accentColor),
            onPressed: () {
              if (ctrl.text.length == 4) {
                state.setPasscode(ctrl.text);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text(
                          'Код-пароль установлен! Замок появился в шапке чатов.')),
                );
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
      animation: state,
      builder: (context, _) {
        final s = state;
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
                activeColor: s.accentColor,
                secondary:
                    Icon(Icons.shield_outlined, color: s.accentColor),
                title: Text('Облачный пароль (2FA)',
                    style: TextStyle(color: s.textColor)),
                value: s.twoFactorEnabled,
                onChanged: (v) {
                  s.twoFactorEnabled = v;
                  s.notifyListeners();
                },
              ),
              ListTile(
                leading: Icon(Icons.visibility_outlined, color: s.accentColor),
                title: Text('Кто видит время захода',
                    style: TextStyle(color: s.textColor)),
                trailing: DropdownButton<String>(
                  dropdownColor: s.surfaceColor,
                  value: s.lastSeenPrivacy,
                  style: TextStyle(color: s.accentColor),
                  underline: const SizedBox(),
                  items: const [
                    DropdownMenuItem(value: 'Все', child: Text('Все')),
                    DropdownMenuItem(value: 'Контакты', child: Text('Контакты')),
                    DropdownMenuItem(value: 'Никто', child: Text('Никто')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      s.lastSeenPrivacy = v;
                      s.notifyListeners();
                    }
                  },
                ),
              ),
              ListTile(
                leading: Icon(Icons.devices_rounded, color: s.accentColor),
                title: Text('Активные устройства',
                    style: TextStyle(color: s.textColor)),
                subtitle: Text('Android • Wost v0.1 Alpha (текущее)',
                    style: TextStyle(color: s.subTextColor)),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ==========================================
// ДАННЫЕ И ПАМЯТЬ
// ==========================================

class DataStorageScreen extends StatelessWidget {
  final WostState state;
  const DataStorageScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final s = state;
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
                    Text(
                      'Занято кэшем Wost',
                      style: TextStyle(color: s.subTextColor),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: s.accentColor,
                        ),
                        onPressed: () {
                          s.clearCache();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Кэш Wost очищен')),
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
                activeColor: s.accentColor,
                title: Text('Автозагрузка по Wi-Fi',
                    style: TextStyle(color: s.textColor)),
                value: s.autoDownloadWifi,
                onChanged: (v) {
                  s.autoDownloadWifi = v;
                  s.notifyListeners();
                },
              ),
              SwitchListTile(
                activeColor: s.accentColor,
                title: Text('Автозагрузка по мобильной сети',
                    style: TextStyle(color: s.textColor)),
                value: s.autoDownloadMobile,
                onChanged: (v) {
                  s.autoDownloadMobile = v;
                  s.notifyListeners();
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
