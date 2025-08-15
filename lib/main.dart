import 'package:english_words/english_words.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_acrylic/flutter_acrylic.dart';

import 'components/canvas.dart';
import 'components/settings.dart';
import 'components/windowmanager.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Window.initialize();

  await Window.setEffect(
    effect: WindowEffect.transparent,
    color: Colors.transparent,
  );

  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => MyAppState(),
      child: MaterialApp(
        title: 'POAT20',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color.fromARGB(255, 45, 112, 0),
          ),
        ),
        home: HomeApp(),
      ),
    );
  }
}

class HomeApp extends StatefulWidget {
  @override
  State<HomeApp> createState() => _HomeAppState();
}

class _HomeAppState extends State<HomeApp> {
  bool _isClickThrough = false;
  bool _showControls = false;
  bool _showSettings = false;
  bool isTemporarilyInteractive = false;
  bool isSettingsHovered = false;
  LogicalKeyboardKey imageKeybind = LogicalKeyboardKey.keyI;

  Color mainColor = const Color.fromARGB(117, 69, 60, 146);

  @override
  void initState() {
    super.initState();
    _setupWindow();
  }

  Future<void> _setupWindow() async {
    await Future.delayed(Duration(milliseconds: 500));
    await WindowManager.setFullscreen(true);
    await WindowManager.setAlwaysOnTop(true);
    await WindowManager.setClickThrough(true);
  }

  Future<void> onHoverInteractiveElement(bool isHovering) async {
    if (isTemporarilyInteractive != isHovering) {
      isTemporarilyInteractive = isHovering;
      // Disable click-through when hovering, enable when not
      await WindowManager.setClickThrough(!isHovering);
      setState(() {});
    }
  }

  Future<void> toggleClickThrough() async {
    _isClickThrough = !_isClickThrough;
    await WindowManager.setClickThrough(_isClickThrough);
    setState(() {});
  }

  void openSettings() {
    setState(() {
      _showSettings = true;
      WindowManager.setClickThrough(false);
    });
  }

  void closeSettings() {
    setState(() {
      _showSettings = false;
      WindowManager.setClickThrough(true);
    });
  }

  void updateMainColor(Color newColor) {
    setState(() {
      mainColor = newColor;
    });
  }

  void onHoverSettings(bool isHovering) {
    if (isSettingsHovered != isHovering) {
      isSettingsHovered = isHovering;
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: KeyboardListener(
        focusNode: FocusNode()..requestFocus(),
        autofocus: true,
        onKeyEvent: (KeyEvent event) {
          if (event is KeyDownEvent) {
            switch (event.logicalKey) {
              case LogicalKeyboardKey.escape:
                SystemNavigator.pop();
              case LogicalKeyboardKey.space:
                toggleClickThrough();
              case LogicalKeyboardKey.shift:
                setState(() => _showControls = !_showControls);
              case LogicalKeyboardKey.tab:
                if (!_showSettings) {
                  openSettings();
                }
            }
          }
        },
        child: Stack(
          children: [
            // Main pinboard canvas
            Canvas(
              color: mainColor,
              onHoverInteractiveElement: onHoverInteractiveElement,
              onHoverSettings: onHoverSettings,
              pauseMousePolling: _showSettings,
              imageKeybind: imageKeybind,
            ),
            if (_showSettings)
              SettingsOverlay(
                mainColor: mainColor,
                onColorChanged: updateMainColor,
                onClose: closeSettings,
                onImageKeybindChanged: (newKey) =>
                    setState(() => imageKeybind = newKey),
              ),

            if (!_showSettings)
              Positioned(
                top: 100,
                right: 10,
                child: AnimatedScale(
                  scale: isSettingsHovered ? 1.15 : 1.0,
                  duration: Duration(milliseconds: 200),
                  curve: Curves.easeOutBack,
                  child: GestureDetector(
                    onTap: openSettings,
                    child: Container(
                      padding: EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            mainColor,
                            const Color.fromARGB(255, 226, 226, 226),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isTemporarilyInteractive
                              ? Colors.white
                              : mainColor,
                          width: isTemporarilyInteractive ? 1.2 : 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isSettingsHovered
                                ? const Color.fromARGB(100, 255, 255, 255)
                                : mainColor,
                            blurRadius: isSettingsHovered ? 10 : 5,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.settings, color: Colors.white, size: 16),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class SettingsButton extends StatefulWidget {
  final VoidCallback onSettingsTap;
  final bool showSettings;

  const SettingsButton({
    Key? key,
    required this.onSettingsTap,
    required this.showSettings,
  }) : super(key: key);

  @override
  State<SettingsButton> createState() => _SettingsButtonState();
}

class _SettingsButtonState extends State<SettingsButton> {
  bool isHovered = false;

  @override
  Widget build(BuildContext context) {
    if (widget.showSettings) return SizedBox.shrink();

    return MouseRegion(
      onEnter: (_) => setState(() => isHovered = true),
      onExit: (_) => setState(() => isHovered = false),
      child: GestureDetector(
        onTap: widget.onSettingsTap,
        child: AnimatedContainer(
          duration: Duration(milliseconds: 200),
          padding: EdgeInsets.all(isHovered ? 12 : 8),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.blue.withOpacity(0.9),
                Colors.purple.withOpacity(0.8),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.blue.withOpacity(0.5),
                blurRadius: isHovered ? 15 : 8,
                offset: Offset(0, isHovered ? 6 : 3),
                spreadRadius: isHovered ? 2 : 0,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.settings,
                color: Colors.white,
                size: isHovered ? 20 : 16,
              ),
              if (isHovered) ...[
                SizedBox(width: 8),
                Text(
                  'SETTINGS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class MyAppState extends ChangeNotifier {
  var current = WordPair.random();

  void getNext() {
    current = WordPair.random();
    notifyListeners();
  }

  var favorites = <WordPair>[];

  void toggleFavorite() {
    if (favorites.contains(current)) {
      favorites.remove(current);
    } else {
      favorites.add(current);
    }
    notifyListeners();
  }
}
