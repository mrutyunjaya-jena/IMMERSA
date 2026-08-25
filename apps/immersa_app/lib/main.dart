import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'screens/ai_studio_screen.dart';
import 'screens/audio_lab_screen.dart';
import 'screens/home_screen.dart';
import 'screens/library_screen.dart';
import 'screens/now_playing_screen.dart';
import 'screens/playlists_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/spatial_8d_screen.dart';
import 'screens/video_player_screen.dart';
import 'services/audio_player_service.dart';
import 'services/library_service.dart';
import 'theme/immersa_theme.dart';
import 'widgets/bottom_player_bar.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: ImmersaColors.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const ImmersaApp());
}

class ImmersaApp extends StatelessWidget {
  const ImmersaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AudioPlayerService()),
        ChangeNotifierProvider(create: (_) => LibraryService()),
      ],
      child: MaterialApp(
        title: 'IMMERSA',
        debugShowCheckedModeBanner: false,
        theme: ImmersaTheme.darkTheme,
        home: const ImmersaMainShell(),
      ),
    );
  }
}

class ImmersaMainShell extends StatefulWidget {
  const ImmersaMainShell({super.key});

  @override
  State<ImmersaMainShell> createState() => _ImmersaMainShellState();
}

class _ImmersaMainShellState extends State<ImmersaMainShell> {
  int _selectedTabIndex = 0;
  bool _isNowPlayingExpanded = false;

  final FocusNode _keyboardFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _keyboardFocusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  void _onKeyEvent(KeyEvent event, AudioPlayerService player) {
    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.space) {
        player.togglePlay();
      } else if (event.logicalKey == LogicalKeyboardKey.keyM) {
        player.toggleMute();
      } else if (event.logicalKey == LogicalKeyboardKey.keyH) {
        player.setHifiMode(!player.dspState.hifiMode);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<AudioPlayerService>();

    final List<Widget> screens = [
      HomeScreen(
        onNavigateToTab: (idx) => setState(() => _selectedTabIndex = idx),
        onOpenNowPlaying: () => setState(() => _isNowPlayingExpanded = true),
      ),
      const LibraryScreen(),
      const AudioLabScreen(),
      const Spatial8dScreen(),
      const AiStudioScreen(),
      VideoPlayerScreen(
        onNavigateToTab: (idx) => setState(() => _selectedTabIndex = idx),
      ),
      const PlaylistsScreen(),
      const SettingsScreen(),
    ];

    return KeyboardListener(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: (event) => _onKeyEvent(event, player),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isMobile = constraints.maxWidth < 720;

          if (isMobile) {
            // Mobile Adaptive Layout with Bottom Navigation Bar
            return Scaffold(
              body: SafeArea(
                bottom: false,
                child: Stack(
                  children: [
                    Column(
                      children: [
                        Expanded(
                          child: IndexedStack(
                            index: _selectedTabIndex,
                            children: screens,
                          ),
                        ),

                        // Global Mobile Bottom Player Bar
                        BottomPlayerBar(
                          onExpandNowPlaying: () {
                            setState(() => _isNowPlayingExpanded = true);
                          },
                        ),
                      ],
                    ),

                    // Full Screen Now Playing Overlay
                    if (_isNowPlayingExpanded)
                      NowPlayingScreen(
                        onBack: () => setState(() => _isNowPlayingExpanded = false),
                        onNavigateToTab: (idx) {
                          setState(() {
                            _isNowPlayingExpanded = false;
                            _selectedTabIndex = idx;
                          });
                        },
                      ),
                  ],
                ),
              ),
              bottomNavigationBar: NavigationBar(
                selectedIndex: _selectedTabIndex.clamp(0, 4),
                backgroundColor: ImmersaColors.surface.withOpacity(0.98),
                indicatorColor: ImmersaColors.neonCyan.withOpacity(0.2),
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                height: 64,
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined, size: 22),
                    selectedIcon: Icon(Icons.home, color: ImmersaColors.neonCyan, size: 22),
                    label: 'Home',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.library_music_outlined, size: 22),
                    selectedIcon: Icon(Icons.library_music, color: ImmersaColors.neonCyan, size: 22),
                    label: 'Library',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.tune_outlined, size: 22),
                    selectedIcon: Icon(Icons.tune, color: ImmersaColors.neonCyan, size: 22),
                    label: 'Audio Lab',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.spatial_audio_off_outlined, size: 22),
                    selectedIcon: Icon(Icons.spatial_audio_off, color: ImmersaColors.neonPurple, size: 22),
                    label: 'Spatial 8D',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.alt_route_outlined, size: 22),
                    selectedIcon: Icon(Icons.alt_route, color: ImmersaColors.roseMagenta, size: 22),
                    label: 'AI Stems',
                  ),
                ],
                onDestinationSelected: (idx) {
                  setState(() => _selectedTabIndex = idx);
                },
              ),
            );
          }

          // Desktop & Tablet Layout with Navigation Rail
          return Scaffold(
            body: Stack(
              children: [
                Row(
                  children: [
                    // Desktop Left Navigation Rail
                    NavigationRail(
                      selectedIndex: _selectedTabIndex,
                      backgroundColor: ImmersaColors.surface.withOpacity(0.95),
                      labelType: NavigationRailLabelType.all,
                      selectedLabelTextStyle: const TextStyle(
                        color: ImmersaColors.neonCyan,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                        letterSpacing: 0.5,
                      ),
                      unselectedLabelTextStyle: const TextStyle(
                        color: ImmersaColors.textMuted,
                        fontSize: 10,
                      ),
                      leading: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16.0),
                        child: Container(
                          padding: const EdgeInsets.all(8.0),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              colors: [ImmersaColors.neonCyan, ImmersaColors.neonPurple],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: ImmersaColors.neonCyanGlow.withOpacity(0.4),
                                blurRadius: 10.0,
                              ),
                            ],
                          ),
                          child: const Icon(Icons.waves, color: Colors.black, size: 24),
                        ),
                      ),
                      destinations: const [
                        NavigationRailDestination(
                          icon: Icon(Icons.home_outlined),
                          selectedIcon: Icon(Icons.home, color: ImmersaColors.neonCyan),
                          label: Text('Home'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.library_music_outlined),
                          selectedIcon: Icon(Icons.library_music, color: ImmersaColors.neonCyan),
                          label: Text('Library'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.tune_outlined),
                          selectedIcon: Icon(Icons.tune, color: ImmersaColors.neonCyan),
                          label: Text('Audio Lab'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.spatial_audio_off_outlined),
                          selectedIcon: Icon(Icons.spatial_audio_off, color: ImmersaColors.neonPurple),
                          label: Text('Spatial 8D'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.alt_route_outlined),
                          selectedIcon: Icon(Icons.alt_route, color: ImmersaColors.roseMagenta),
                          label: Text('AI Studio'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.movie_creation_outlined),
                          selectedIcon: Icon(Icons.movie_creation, color: ImmersaColors.neonEmerald),
                          label: Text('Video'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.playlist_play_outlined),
                          selectedIcon: Icon(Icons.playlist_play, color: ImmersaColors.sunsetGold),
                          label: Text('Playlists'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.settings_outlined),
                          selectedIcon: Icon(Icons.settings, color: ImmersaColors.textPrimary),
                          label: Text('Settings'),
                        ),
                      ],
                      onDestinationSelected: (idx) {
                        setState(() => _selectedTabIndex = idx);
                      },
                    ),

                    const VerticalDivider(thickness: 1, width: 1, color: ImmersaColors.glassBorder),

                    // Main Screen Display Area
                    Expanded(
                      child: Column(
                        children: [
                          Expanded(
                            child: IndexedStack(
                              index: _selectedTabIndex,
                              children: screens,
                            ),
                          ),

                          // Global Desktop Bottom Player Bar
                          BottomPlayerBar(
                            onExpandNowPlaying: () {
                              setState(() => _isNowPlayingExpanded = true);
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // Full Screen Now Playing Overlay
                if (_isNowPlayingExpanded)
                  NowPlayingScreen(
                    onBack: () => setState(() => _isNowPlayingExpanded = false),
                    onNavigateToTab: (idx) {
                      setState(() {
                        _isNowPlayingExpanded = false;
                        _selectedTabIndex = idx;
                      });
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
