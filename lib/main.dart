import 'package:english_words/english_words.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_acrylic/flutter_acrylic.dart';

import 'package:poat20/components/canvas.dart';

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

  @override
  void initState() {
    super.initState();
    _setupWindow();
  }

  Future<void> _setupWindow() async {
    await Future.delayed(Duration(milliseconds: 500));
    await WindowManager.setAlwaysOnTop(true);
    await WindowManager.setClickThrough(_isClickThrough);
  }

  Future<void> _toggleClickThrough() async {
    _isClickThrough = !_isClickThrough;
    await WindowManager.setClickThrough(_isClickThrough);
    setState(() {});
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
                break;
              case LogicalKeyboardKey.space:
                _toggleClickThrough();
                break;
              case LogicalKeyboardKey.tab:
                setState(() => _showControls = !_showControls);
                break;
            }
          }
        },
        child: Stack(
          children: [
            // Main pinboard canvas
            Canvas(isClickThrough: _isClickThrough),

            // Status indicator
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _isClickThrough
                      ? Colors.red.withOpacity(0.9)
                      : Colors.green.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white, width: 1),
                ),
                child: Text(
                  _isClickThrough ? 'Click-Through' : 'Interactive',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

            // Instructions (only show when interactive)
            if (!_isClickThrough)
              Positioned(
                top: 50,
                left: 10,
                child: Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Canvas Mode:\n• Tap to add note\n• Drag to move\n• Double-tap to edit\n• Hover + X to delete',
                    style: TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class DraggableNote extends StatefulWidget {
  final String initialText;

  const DraggableNote({Key? key, required this.initialText}) : super(key: key);

  @override
  State<DraggableNote> createState() => _DraggableNoteState();
}

class _DraggableNoteState extends State<DraggableNote> {
  late String text;
  bool isEditing = false;

  @override
  void initState() {
    super.initState();
    text = widget.initialText;
  }

  @override
  Widget build(BuildContext context) {
    return Draggable(
      feedback: _buildNoteCard(isDragging: true),
      child: GestureDetector(
        onDoubleTap: () => setState(() => isEditing = true),
        child: _buildNoteCard(),
      ),
      onDragEnd: (details) {
        // Could save position here
        print('Note moved to: ${details.offset}');
      },
    );
  }

  Widget _buildNoteCard({bool isDragging = false}) {
    return Container(
      width: 200,
      constraints: BoxConstraints(minHeight: 100),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDragging
            ? Colors.yellow.withAlpha(200)
            : Colors.yellow.withAlpha(230),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(2, 2)),
        ],
      ),
      child: isEditing && !isDragging
          ? TextField(
              controller: TextEditingController(text: text),
              decoration: InputDecoration.collapsed(hintText: 'Enter text...'),
              maxLines: null,
              autofocus: true,
              onSubmitted: (newText) {
                setState(() {
                  text = newText;
                  isEditing = false;
                });
              },
              onEditingComplete: () {
                setState(() => isEditing = false);
              },
            )
          : Text(text, style: TextStyle(color: Colors.black87, fontSize: 14)),
    );
  }
}

class WindowManager {
  static const MethodChannel _channel = MethodChannel('window_manager');

  static Future<void> setClickThrough(bool enabled) async {
    try {
      await _channel.invokeMethod('setClickThrough', enabled);
    } on PlatformException catch (e) {
      print("Failed to set click through: ${e.message}");
    }
  }

  static Future<void> setFullscreen() async {
    try {
      await _channel.invokeMethod('setFullscreen');
    } on PlatformException catch (e) {
      print("Failed to set fullscreen: ${e.message}");
    }
  }

  static Future<void> setAlwaysOnTop(bool enabled) async {
    try {
      await _channel.invokeMethod('setAlwaysOnTop', enabled);
    } on PlatformException catch (e) {
      print("Failed to set always on top: ${e.message}");
    }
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
