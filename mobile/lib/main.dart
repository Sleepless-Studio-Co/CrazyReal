import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_links/app_links.dart';
import 'package:firebase_core/firebase_core.dart';
import 'l10n/app_localizations.dart';
import 'locale_notifier.dart';
import 'theme_notifier.dart';
import 'home_page.dart';
import 'friend_page.dart';
import 'new_post_page.dart';
import 'map_page.dart';
import 'account_page.dart';
import 'banned_page.dart';
import 'auth/auth_service.dart';
import 'auth/login_page.dart';
import 'guest_share_page.dart';
import 'services/chat_socket_service.dart';
import 'services/notification_service.dart';
import 'services/global_notification_service.dart';
import 'services/fcm_service.dart';
import 'widgets/paper.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (error) {
    debugPrint('[firebase] unavailable: $error');
  }
  await dotenv.load(fileName: ".env");
  final prefs = await SharedPreferences.getInstance();
  final savedLang = prefs.getString('app_locale') ?? 'en';
  appLocale.value = Locale(savedLang, '');
  appThemeMode.value = themeModeFromString(prefs.getString('theme_mode'));
  await NotificationService().init(navKey: navigatorKey);
  await FcmService.instance.init();
  final initialShareToken = await _readInitialShareToken();
  runApp(MyApp(initialShareToken: initialShareToken));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.initialShareToken});

  final String? initialShareToken;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: appLocale,
      builder: (context, locale, _) {
        return ValueListenableBuilder<ThemeMode>(
          valueListenable: appThemeMode,
          builder: (context, themeMode, _) => MaterialApp(
            navigatorKey: navigatorKey,
            title: 'CrazyReal',
            locale: locale,
            themeMode: themeMode,
            theme: paperTheme(Brightness.light),
            darkTheme: paperTheme(Brightness.dark),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [
              Locale('en', ''),
              Locale('fr', ''),
            ],
            home: AuthGate(initialShareToken: initialShareToken),
          ),
        );
      },
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key, this.initialShareToken});

  final String? initialShareToken;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final AuthService _authService = AuthService();
  final ChatSocketService _chatSocket = ChatSocketService();
  bool _isLoading = true;
  bool _isAuthenticated = false;
  bool _isBanned = false;
  String? _banReason;
  String? _shareToken;
  StreamSubscription<Uri>? _shareLinkSubscription;

  @override
  void initState() {
    super.initState();
    _shareToken = widget.initialShareToken;
    _shareLinkSubscription = AppLinks().uriLinkStream.listen((uri) {
      final token = _shareTokenFromUri(uri);
      if (token != null && mounted && !_isAuthenticated) {
        setState(() => _shareToken = token);
      }
    });
    GlobalNotificationService().setUserBannedHandler(_handleUserBanned);
    _checkAuth();
  }

  @override
  void dispose() {
    _shareLinkSubscription?.cancel();
    super.dispose();
  }

  Future<void> _checkAuth() async {
    final isLoggedIn = await _authService.isLoggedIn();
    if (!mounted) return;

    if (isLoggedIn) {
      final profile = await _authService.fetchProfile();
      final user = profile ?? await _authService.getUser();
      _isBanned = user?['isBanned'] == true;
      _banReason = user?['banReason']?.toString();
      await FcmService.instance.registerForUser();
      _chatSocket.connect();
      GlobalNotificationService().connect();
    }

    setState(() {
      _isAuthenticated = isLoggedIn;
      _isLoading = false;
    });
    FcmService.instance.handlePendingNavigation();
  }

  void _handleAuthSuccess() {
    if (!mounted) return;
    _loadBanState();
    _chatSocket.connect();
    FcmService.instance.registerForUser();
    GlobalNotificationService().connect();
    setState(() {
      _isAuthenticated = true;
      _shareToken = null;
    });
    FcmService.instance.handlePendingNavigation();
  }

  void _handleUserBanned(String? reason) {
    if (!mounted) return;
    _chatSocket.disconnect();
    GlobalNotificationService().disconnect();
    setState(() {
      _isBanned = true;
      _banReason = reason;
    });
  }

  Future<void> _loadBanState() async {
    final user = await _authService.getUser();
    if (!mounted) return;
    setState(() {
      _isBanned = user?['isBanned'] == true;
      _banReason = user?['banReason']?.toString();
    });
  }

  void _handleUserBanned(String? reason) {
    if (!mounted) return;
    _chatSocket.disconnect();
    GlobalNotificationService().disconnect();
    setState(() {
      _isBanned = true;
      _banReason = reason;
    });
  }

  Future<void> _loadBanState() async {
    final user = await _authService.getUser();
    if (!mounted) return;
    setState(() {
      _isBanned = user?['isBanned'] == true;
      _banReason = user?['banReason']?.toString();
    });
  }

  Future<void> _handleUnauthorized() async {
    final refreshed = await _authService.restoreSession();
    if (!mounted) return;

    if (refreshed) {
      _chatSocket.connect();
      setState(() {
        _isAuthenticated = true;
      });
      return;
    }

    await _handleLogout();
  }

  Future<void> _handleLogout() async {
    await FcmService.instance.unregister();
    _chatSocket.disconnect();
    GlobalNotificationService().disconnect();
    await _authService.logout();
    if (!mounted) return;

    setState(() {
      _isAuthenticated = false;
      _isBanned = false;
      _banReason = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_shareToken != null) {
      return GuestSharePage(
        token: _shareToken!,
        isAuthenticated: _isAuthenticated,
        onAuthSuccess: _handleAuthSuccess,
      );
    }

    if (!_isAuthenticated) {
      return LoginPage(onAuthSuccess: _handleAuthSuccess);
    }

    if (_isBanned) {
      return BannedPage(
        reason: _banReason,
        onLoggedOut: _handleLogout,
      );
    }

    return MainScreen(
      onLoggedOut: () => _handleLogout(),
      onUnauthorized: () => _handleUnauthorized(),
    );
  }
}

Future<String?> _readInitialShareToken() async {
  final uri = await AppLinks().getInitialLink();
  return _shareTokenFromUri(uri);
}

String? _shareTokenFromUri(Uri? uri) {
  if (uri == null) return null;
  if (uri.scheme == 'crazyreal' && uri.host == 'share') {
    return uri.pathSegments.isEmpty ? null : uri.pathSegments.first;
  }
  if (uri.pathSegments.length >= 2 && uri.pathSegments.first == 'share') {
    return uri.pathSegments[1];
  }
  return null;
}

class MainScreen extends StatefulWidget {
  const MainScreen({
    super.key,
    required this.onLoggedOut,
    required this.onUnauthorized,
  });

  final VoidCallback onLoggedOut;
  final VoidCallback onUnauthorized;

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  final GlobalKey<HomePageState> _homeKey = GlobalKey<HomePageState>();

  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = <Widget>[
      HomePage(
        key: _homeKey,
        onUnauthorized: widget.onUnauthorized,
        onPublishTap: () => _onItemTapped(2),
      ),
      FriendPage(onUnauthorized: widget.onUnauthorized),
      _buildNewPage(),
      MapPage(
        onUnauthorized: widget.onUnauthorized,
        onSendChallenge: _openCameraFor,
      ),
      AccountPage(
        onLoggedOut: widget.onLoggedOut,
        onUnauthorized: widget.onUnauthorized,
      ),
    ];
  }

  Widget _buildNewPage([Map<String, dynamic>? challenge]) => NewPage(
        onUnauthorized: widget.onUnauthorized,
        onPostCreated: _onPostCreated,
        initialChallenge: challenge,
      );

  // Ouvre la caméra sur un défi précis (depuis la carte).
  void _openCameraFor(Map<String, dynamic> challenge) {
    _pages[2] = _buildNewPage(challenge);
    _onItemTapped(2);
  }

  void _onPostCreated() {
    _pages[2] = _buildNewPage();
    _homeKey.currentState?.refreshFeed(showLoading: false);
    _onItemTapped(0);
  }

  void _onItemTapped(int index) {
    final previousIndex = _selectedIndex;
    setState(() {
      _selectedIndex = index;
    });

    if (previousIndex == 0 && index != 0) {
      _homeKey.currentState?.setActive(false);
    }
    if (index == 0) {
      _homeKey.currentState?.setActive(true);
      _homeKey.currentState?.refreshFeed(showLoading: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        items: <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: const Icon(Icons.home),
            label: l10n.home,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.people),
            label: l10n.friends,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.add_box_outlined),
            label: l10n.newPost,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.map),
            label: l10n.map,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.account_circle),
            label: l10n.account,
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Theme.of(context).colorScheme.onSurfaceVariant,
        backgroundColor: Theme.of(context).colorScheme.surface,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          // Via la barre, la caméra revient sur le défi global.
          if (index == 2 && _selectedIndex != 2) _pages[2] = _buildNewPage();
          _onItemTapped(index);
        },
      ),
    );
  }
}
