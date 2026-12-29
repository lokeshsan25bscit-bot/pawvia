import 'package:material_ui/material_ui.dart';

import 'models/pawwia_models.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/auth_screens.dart';
import 'screens/community_screen.dart';
import 'screens/home_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/pet_detail_screen.dart';
import 'screens/pet_directory_screen.dart';
import 'screens/pet_form_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/pawwia_store.dart';
import 'theme/app_theme.dart';

enum _AuthScreen { welcome, login, signup }

class PawwiaApp extends StatefulWidget {
  const PawwiaApp({super.key, this.store});

  final PawwiaStore? store;

  @override
  State<PawwiaApp> createState() => _PawwiaAppState();
}

class _PawwiaAppState extends State<PawwiaApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final PawwiaStore _store;
  late final bool _ownsStore;

  bool _showSplash = true;
  bool _ready = false;
  _AuthScreen _authScreen = _AuthScreen.welcome;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _ownsStore = widget.store == null;
    _store = widget.store ?? PawwiaStore();
    _initStore();
  }

  Future<void> _initStore() async {
    await _store.initialize();
    if (mounted) {
      setState(() => _ready = true);
    }
  }

  @override
  void dispose() {
    if (_ownsStore) {
      _store.dispose();
    }
    super.dispose();
  }

  void _openPetDetail(PetRecord pet) {
    _navigatorKey.currentState?.push(
      MaterialPageRoute<void>(
        builder: (routeContext) => PetDetailScreen(
          store: _store,
          petId: pet.id,
          onEdit: (current) => _openPetForm(existingPet: current),
          onReportMissing: (current) => showMissingReportDialog(
            routeContext,
            _store,
            fromPet: current,
          ),
        ),
      ),
    );
  }

  void _openPetForm({PetRecord? existingPet}) {
    _navigatorKey.currentState?.push(
      MaterialPageRoute<void>(
        builder: (_) => PetFormScreen(store: _store, existingPet: existingPet),
      ),
    );
  }

  void _openNotifications() {
    _navigatorKey.currentState?.push(
      MaterialPageRoute<void>(
        builder: (_) => NotificationsScreen(store: _store),
      ),
    );
  }

  void _openAdminDashboard() {
    _navigatorKey.currentState?.push(
      MaterialPageRoute<void>(
        builder: (_) => AdminDashboardScreen(
          store: _store,
          onOpenPet: _openPetDetail,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final isDark = _store.settings.darkMode;
        return MaterialApp(
          navigatorKey: _navigatorKey,
          title: 'Pawwia',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          home: _buildHome(),
        );
      },
    );
  }

  Widget _buildHome() {
    if (_showSplash || !_ready) {
      return SplashScreen(
        onFinished: () => setState(() => _showSplash = false),
      );
    }

    if (!_store.isAuthenticated) {
      return switch (_authScreen) {
        _AuthScreen.welcome => WelcomeScreen(
          onGetStarted: () => setState(() => _authScreen = _AuthScreen.signup),
          onLogin: () => setState(() => _authScreen = _AuthScreen.login),
        ),
        _AuthScreen.login => LoginScreen(
          store: _store,
          onAuthenticated: () => setState(() => _selectedIndex = 0),
          onBack: () => setState(() => _authScreen = _AuthScreen.welcome),
          onGoToSignUp: () => setState(() => _authScreen = _AuthScreen.signup),
          onForgotPassword: () {
            _navigatorKey.currentState?.push(
              MaterialPageRoute<void>(
                builder: (_) => ForgotPasswordScreen(store: _store),
              ),
            );
          },
        ),
        _AuthScreen.signup => RegistrationScreen(
          store: _store,
          onAuthenticated: () => setState(() => _selectedIndex = 0),
          onBack: () => setState(() => _authScreen = _AuthScreen.welcome),
        ),
      };
    }

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          HomeScreen(
            store: _store,
            onOpenPet: _openPetDetail,
            onAddPet: _openPetForm,
            onOpenDirectory: () => setState(() => _selectedIndex = 1),
            onOpenCommunity: () => setState(() => _selectedIndex = 2),
            onReportMissing: () => showMissingReportDialog(
              _navigatorKey.currentContext ?? context,
              _store,
            ),
            onOpenNotifications: _openNotifications,
            onOpenAdmin: _openAdminDashboard,
          ),
          PetDirectoryScreen(
            store: _store,
            onOpenPet: _openPetDetail,
            onAddPet: _openPetForm,
          ),
          CommunityScreen(
            store: _store,
            onOpenNotifications: _openNotifications,
          ),
          ProfileScreen(
            store: _store,
            onOpenPet: _openPetDetail,
            onAddPet: _openPetForm,
          ),
          SettingsScreen(
            store: _store,
            onOpenProfile: () => setState(() => _selectedIndex = 3),
            onOpenAdmin: _openAdminDashboard,
            onLogout: () => setState(() {
              _authScreen = _AuthScreen.welcome;
              _selectedIndex = 0;
            }),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.pets_outlined),
            selectedIcon: Icon(Icons.pets),
            label: 'Directory',
          ),
          NavigationDestination(
            icon: Icon(Icons.campaign_outlined),
            selectedIcon: Icon(Icons.campaign),
            label: 'Updates',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
