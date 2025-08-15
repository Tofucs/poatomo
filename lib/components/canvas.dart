import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:async';
import 'windowmanager.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';

class PinnableItem {
  String id;
  Offset position;
  String? imagePath;
  String? text;
  Size size;
  bool isImage;

  PinnableItem({
    required this.id,
    required this.position,
    this.imagePath,
    this.text,
    this.size = const Size(200, 150),
    this.isImage = false,
  });
}

class Canvas extends StatefulWidget {
  final Color color;
  final Function(bool) onHoverInteractiveElement;
  final Function(bool) onHoverSettings;
  final bool pauseMousePolling;
  final LogicalKeyboardKey imageKeybind;

  const Canvas({
    Key? key,
    required this.color,
    required this.onHoverInteractiveElement,
    required this.onHoverSettings,
    this.pauseMousePolling = false,
    required this.imageKeybind,
  }) : super(key: key);

  @override
  State<Canvas> createState() => _CanvasState();
}

class _CanvasState extends State<Canvas> {
  List<PinnableItem> items = [];
  String? dragItemId;
  Timer? mouseCheckTimer;
  bool _wasHoveringElement = false;
  bool _wasHoveringSettings = false;

  @override
  void initState() {
    super.initState();
    _addSampleItems();
    startMousePositionChecking();
  }

  @override
  void dispose() {
    mouseCheckTimer?.cancel();
    super.dispose();
  }

  void pauseMousePositionChecking() {
    mouseCheckTimer?.cancel();
    mouseCheckTimer = null;
    print("DEBUG: Mouse polling paused");
  }

  void resumeMousePositionChecking() {
    if (mouseCheckTimer == null && !widget.pauseMousePolling) {
      mouseCheckTimer = Timer.periodic(Duration(milliseconds: 50), (timer) {
        _checkMousePosition();
      });
      print("DEBUG: Mouse polling resumed");
    }
  }

  @override
  void didUpdateWidget(Canvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Pause or resume polling based on the pauseMousePolling parameter
    if (widget.pauseMousePolling != oldWidget.pauseMousePolling) {
      if (widget.pauseMousePolling) {
        pauseMousePositionChecking();
      } else {
        resumeMousePositionChecking();
      }
    }
  }

  void _addSampleItems() {
    items.addAll([
      PinnableItem(
        id: '1',
        position: Offset(500, 150),
        text: 'Image Placeholder\n(Drop images here)',
        size: Size(200, 200),
        isImage: false,
      ),

      PinnableItem(
        id: '2',
        position: Offset(300, 300),
        text: 'Double-tap to select image',
        size: Size(200, 150),
        isImage: true, // ← This is an image item
        imagePath: null, // ← But no image selected yet
      ),
    ]);
  }

  void _addTextItem(Offset position) {
    setState(() {
      items.add(
        PinnableItem(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          position: position,
          text: 'New Note',
          size: Size(150, 100),
        ),
      );
    });
  }

  Future<void> _addImageItem(Offset position) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        String imagePath = result.files.single.path!;

        // Get image dimensions and scale down by 4
        Size imageSize = await getImageDimensions(imagePath);
        Size scaledSize = Size(imageSize.width / 4, imageSize.height / 4);

        setState(() {
          items.add(
            PinnableItem(
              id: DateTime.now().millisecondsSinceEpoch.toString(),
              position: position,
              imagePath: imagePath,
              size: scaledSize,
              isImage: true,
            ),
          );
        });

        print(
          "DEBUG: Added image ${imageSize.width}x${imageSize.height} scaled to ${scaledSize.width}x${scaledSize.height}",
        );
      }
    } catch (e) {
      print("Error adding image: $e");
    }
  }

  Future<Size> getImageDimensions(String imagePath) async {
    File imageFile = File(imagePath);
    Uint8List bytes = await imageFile.readAsBytes();
    ui.Codec codec = await ui.instantiateImageCodec(bytes);
    ui.FrameInfo frameInfo = await codec.getNextFrame();

    return Size(
      frameInfo.image.width.toDouble(),
      frameInfo.image.height.toDouble(),
    );
  }

  void _updateItemPosition(String id, Offset newPos) {
    setState(() {
      final item = items.firstWhere((item) => item.id == id);
      item.position = newPos;
    });
    print(
      "DEBUG: Item $id new position confirmed: ${items.firstWhere((item) => item.id == id).position}",
    );
  }

  void startMousePositionChecking() {
    mouseCheckTimer = Timer.periodic(Duration(milliseconds: 50), (timer) {
      _checkMousePosition();
    });
  }

  Future<void> _checkMousePosition() async {
    try {
      final mousePos = await WindowManager.getMousePosition(true);
      if (mousePos == null) return;

      // Check if mouse is over any interactive element
      bool isHoveringElement = isMouseOverAnyElement(mousePos);

      bool isHoveringSettings = isMouseOverSettings(mousePos);

      if (isHoveringElement != _wasHoveringElement) {
        _wasHoveringElement = isHoveringElement;
        widget.onHoverInteractiveElement(isHoveringElement);
        print("DEBUG: Mouse over element: $isHoveringElement");
      }
      if (isHoveringSettings != _wasHoveringSettings) {
        _wasHoveringSettings = isHoveringSettings;
        widget.onHoverSettings(isHoveringSettings);
        print("DEBUG: Mouse over settings button: $isHoveringSettings");
      }
    } catch (e) {
      print("Error checking mouse position: $e");
    }
  }

  bool isMouseOverAnyElement(Offset mousePos) {
    for (final item in items) {
      final itemRect = Rect.fromLTWH(
        item.position.dx,
        item.position.dy,
        item.size.width,
        item.size.height,
      );

      if (itemRect.contains(mousePos)) {
        return true;
      }
    }

    return isMouseOverSettings(mousePos);
  }

  bool isMouseOverSettings(Offset mousePos) {
    final screenWidth = MediaQuery.of(context).size.width;
    final settingsRect = Rect.fromLTWH(
      screenWidth - 90, // right: 10 + some margin for button width
      100, // top: 100 (matches main.dart)
      80, // estimated button width
      40, // estimated button height
    );

    if (settingsRect.contains(mousePos)) {
      print("DEBUG: Mouse over settings button area");
      return true;
    }

    return false;
  }

  void _removeItem(String id) {
    setState(() {
      items.removeWhere((item) => item.id == id);
    });
  }

  void handleKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent) {
      if (event.logicalKey == widget.imageKeybind &&
          HardwareKeyboard.instance.isControlPressed) {
        print("image shortcut used");
        _addImageItem(Offset(300, 300));
      }
      // Ctrl+T for new text note
      else if (event.logicalKey == LogicalKeyboardKey.keyT &&
          HardwareKeyboard.instance.isControlPressed) {
        _addTextItem(Offset(200, 200));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: FocusNode()..requestFocus(),
      autofocus: true,
      onKeyEvent: handleKeyEvent,
      child: GestureDetector(
        child: Container(
          width: double.infinity,
          height: double.infinity,
          color: Colors.transparent,
          child: Stack(
            children: [
              Positioned.fill(child: Container(color: Colors.transparent)),

              // Render all pinboard items
              ...items.map(
                (item) => DraggableContainer(
                  key: ValueKey(item.id),
                  item: item,
                  isInteractive: true,
                  onPositionChanged: (newPosition) =>
                      _updateItemPosition(item.id, newPosition),
                  onDelete: () => _removeItem(item.id),
                  onEdit: (newText) {
                    setState(() {
                      item.text = newText;
                    });
                  },
                  mainColor: widget.color,
                  onImageChange: (newImagePath) async {
                    Size newSize = await getImageDimensions(newImagePath);
                    setState(() {
                      item.imagePath = newImagePath;
                      item.size = Size(newSize.width / 4, newSize.height / 4);
                    });
                  },
                  onSizeChange: (newSize) {
                    print("DEBUG: Parent received new size: $newSize");
                    setState(() => item.size = newSize);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DraggableContainer extends StatefulWidget {
  final PinnableItem item;
  final bool isInteractive;
  final Function(Offset) onPositionChanged;
  final VoidCallback onDelete;
  final Function(String) onEdit;
  final Color mainColor;
  final Function(String) onImageChange;
  final Function(Size) onSizeChange;

  const DraggableContainer({
    Key? key,
    required this.item,
    required this.isInteractive,
    required this.onPositionChanged,
    required this.onDelete,
    required this.onEdit,
    required this.mainColor,
    required this.onImageChange,
    required this.onSizeChange,
  }) : super(key: key);

  @override
  State<DraggableContainer> createState() => _DraggableContainerState();
}

class _DraggableContainerState extends State<DraggableContainer>
    with SingleTickerProviderStateMixin {
  bool isEditing = false;
  bool isHovered = false;
  bool isResizing = false;
  bool isDragging = false;
  late TextEditingController textController;
  Size? originalImageSize;

  Offset _dragStartOffset = Offset.zero;
  Offset _startPosition = Offset.zero;

  late AnimationController _positionController;
  late Animation<Offset> _positionAnimation;
  Offset _animatedPosition = Offset.zero;

  @override
  void initState() {
    super.initState();
    textController = TextEditingController(text: widget.item.text ?? '');
    loadOriginalImageSize();

    _animatedPosition = widget.item.position;
    _positionController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 280),
    );
    _positionAnimation =
        Tween<Offset>(
            begin: _animatedPosition,
            end: widget.item.position,
          ).animate(
            CurvedAnimation(parent: _positionController, curve: Curves.easeOut),
          )
          ..addListener(() {
            setState(() {
              _animatedPosition = _positionAnimation.value;
            });
          });
  }

  @override
  void didUpdateWidget(covariant DraggableContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.item.position != _animatedPosition) {
      _positionAnimation =
          Tween<Offset>(
            begin: _animatedPosition,
            end: widget.item.position,
          ).animate(
            CurvedAnimation(parent: _positionController, curve: Curves.easeOut),
          );
      _positionController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    textController.dispose();
    super.dispose();
  }

  Future<void> loadOriginalImageSize() async {
    if (widget.item.isImage && widget.item.imagePath != null) {
      try {
        File imageFile = File(widget.item.imagePath!);
        if (imageFile.existsSync()) {
          Uint8List bytes = await imageFile.readAsBytes();
          ui.Codec codec = await ui.instantiateImageCodec(bytes);
          ui.FrameInfo frameInfo = await codec.getNextFrame();

          setState(() {
            originalImageSize = Size(
              frameInfo.image.width.toDouble() / 2.0,
              frameInfo.image.height.toDouble() / 2.0,
            );
          });
        }
      } catch (e) {
        print("Error loading original image size: $e");
      }
    }
  }

  void setHovered(bool hovered) {
    if (isHovered != hovered) {
      setState(() {
        isHovered = hovered;
      });
    }
  }

  void resizeImage(double deltaX, double deltaY, String anchor) {
    print("DEBUG: resize image start");
    if (originalImageSize == null) {
      print("DEBUG: Original image size not loaded yet");
      return;
    }

    double delta = deltaX.abs() > deltaY.abs() ? deltaX : deltaY;
    delta = delta / (widget.item.size.width * 0.006);
    double newWidth = (widget.item.size.width + delta).clamp(
      50.0,
      originalImageSize!.width * 2,
    );
    double aspectRatio = originalImageSize!.width / originalImageSize!.height;
    double newHeight = newWidth / aspectRatio;

    if (newHeight < 50.0) {
      newHeight = 50.0;
      newWidth = newHeight * aspectRatio;
    }

    Offset newPosition = widget.item.position;
    if (anchor == 'topLeft') {
      newPosition =
          widget.item.position +
          Offset(
            widget.item.size.width - newWidth,
            widget.item.size.height - newHeight,
          );
    } else if (anchor == 'topRight') {
      newPosition =
          widget.item.position + Offset(0, widget.item.size.height - newHeight);
    } else if (anchor == 'bottomLeft') {
      newPosition =
          widget.item.position + Offset(widget.item.size.width - newWidth, 0);
    }

    widget.onSizeChange(Size(newWidth, newHeight));
    widget.onPositionChanged(newPosition);
  }

  Future<void> _editImage() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        String newImagePath = result.files.single.path!;
        widget.onImageChange(newImagePath);
        setState(() => isEditing = false);
        print("loading original image size after change");
        loadOriginalImageSize();
      }
    } catch (e) {
      print("Error changing image: $e");
    }
  }

  Widget _buildImageWidget() {
    // Check if image path exists and file is valid
    if (widget.item.imagePath != null &&
        File(widget.item.imagePath!).existsSync()) {
      // Show actual image
      return GestureDetector(
        onSecondaryTap: widget.onDelete,
        child: Container(
          width: widget.item.size.width,
          height: widget.item.size.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isHovered ? widget.mainColor : Colors.white.withAlpha(100),
              width: isHovered ? 2 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: isHovered ? widget.mainColor : Colors.black26,
                blurRadius: isHovered ? 8 : 4,
                offset: Offset(2, 2),
              ),
            ],
          ),
          child: Stack(
            children: [
              // Image
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  File(widget.item.imagePath!),
                  width: widget.item.size.width,
                  height: widget.item.size.height,
                  fit: BoxFit.cover,
                ),
              ),

              // Image indicator
              if (isHovered)
                Positioned(
                  top: 4,
                  left: 4,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: widget.mainColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    } else {
      // Show empty image placeholder
      return Container(
        width: widget.item.size.width,
        height: widget.item.size.height,
        decoration: BoxDecoration(
          color: Colors.grey.withAlpha(100),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isHovered ? widget.mainColor : Colors.grey.withAlpha(150),
            width: isHovered ? 3 : 2,
            style: BorderStyle.solid,
          ),
          boxShadow: [
            BoxShadow(
              color: isHovered ? widget.mainColor : Colors.black26,
              blurRadius: isHovered ? 8 : 4,
              offset: Offset(2, 2),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Placeholder content
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.image_outlined,
                    size: 40,
                    color: isHovered ? widget.mainColor : Colors.white70,
                  ),
                  SizedBox(height: 8),
                  Text(
                    widget.item.text ?? 'Double-tap to\nselect image',
                    style: TextStyle(
                      color: isHovered ? widget.mainColor : Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildTextWidget() {
    final color = widget.mainColor;
    if (isEditing && widget.isInteractive) {
      return Container(
        width: widget.item.size.width,
        height: widget.item.size.height,
        padding: EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.blue, width: 2),
        ),
        child: TextField(
          controller: textController,
          maxLines: null,
          autofocus: true,
          decoration: InputDecoration.collapsed(hintText: 'Enter text...'),
          onSubmitted: (value) {
            widget.onEdit(value);
            setState(() => isEditing = false);
          },
        ),
      );
    }

    return Container(
      width: widget.item.size.width,
      height: widget.item.size.height,
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withAlpha(180),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isHovered ? color.brighten(0.2) : color.darken(0.2),
          width: isHovered ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: isHovered ? 6 : 3,
            offset: Offset(2, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          Center(
            child: Text(
              widget.item.text ?? '',
              style: TextStyle(color: Colors.black87, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ),

          if (isHovered && widget.isInteractive)
            Positioned(
              top: 5,
              right: 5,
              child: GestureDetector(
                onTap: () {
                  print(
                    "DEBUG: Delete button tapped for item ${widget.item.id}",
                  );
                  widget.onDelete();
                },
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: const Color.fromARGB(26, 31, 2, 0),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.close, color: Colors.white, size: 12),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget baseChild = GestureDetector(
      onDoubleTap: widget.isInteractive
          ? () {
              if (widget.item.isImage) {
                _editImage();
              } else {
                setState(() => isEditing = true);
              }
            }
          : null,
      child: widget.item.isImage ? _buildImageWidget() : _buildTextWidget(),
    );

    if (!widget.isInteractive) {
      return Positioned(
        left: widget.item.position.dx,
        top: widget.item.position.dy,
        child: baseChild,
      );
    }

    Widget mainContent = GestureDetector(
      onPanStart: (details) {
        setState(() => isDragging = true);
        _dragStartOffset = details.globalPosition;
        _startPosition = widget.item.position;
      },
      onPanUpdate: (details) {
        Offset delta = details.globalPosition - _dragStartOffset;
        Offset newPosition = _startPosition + delta;
        widget.onPositionChanged(newPosition);
      },
      onPanEnd: (details) {
        setState(() => isDragging = false);
      },
      child: baseChild,
    );

    Widget hoverableContent = MouseRegion(
      onEnter: (_) {
        setState(() => isHovered = true);
        print("DEBUG: draggable item hovered");
        setHovered(true);
      },
      onExit: (_) {
        // Only clear hover if not resizing
        setState(() => isHovered = false);
        print("DEBUG: draggable item stopped hover");
        setHovered(false);
      },
      child: mainContent,
    );

    Widget contentWithResize = Stack(
      children: [
        hoverableContent,

        if (isHovered && widget.item.isImage && widget.isInteractive) ...[
          Positioned(
            top: 0,
            left: 0,
            child: _buildDirectResizeHandle(
              onPanUpdate: (details) =>
                  resizeImage(-details.delta.dx, -details.delta.dy, 'topLeft'),
              cursor: SystemMouseCursors.resizeUpLeft,
            ),
          ),

          Positioned(
            top: 0,
            right: 0,
            child: _buildDirectResizeHandle(
              onPanUpdate: (details) =>
                  resizeImage(details.delta.dx, -details.delta.dy, 'topRight'),
              cursor: SystemMouseCursors.resizeUpRight,
            ),
          ),

          Positioned(
            bottom: 0,
            left: 0,
            child: _buildDirectResizeHandle(
              onPanUpdate: (details) => resizeImage(
                -details.delta.dx,
                details.delta.dy,
                'bottomLeft',
              ),
              cursor: SystemMouseCursors.resizeDownLeft,
            ),
          ),

          Positioned(
            bottom: 0,
            right: 0,
            child: _buildDirectResizeHandle(
              onPanUpdate: (details) => resizeImage(
                details.delta.dx,
                details.delta.dy,
                'bottomRight',
              ),
              cursor: SystemMouseCursors.resizeDownRight,
            ),
          ),
        ],
      ],
    );

    return Positioned(
      left: _animatedPosition.dx,
      top: _animatedPosition.dy,
      child: AnimatedScale(
        scale: isHovered || isDragging ? 1.04 : 1.0,
        duration: Duration(milliseconds: 300),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: Duration(milliseconds: 300),
          curve: Curves.easeOut,
          width: widget.item.size.width,
          height: widget.item.size.height,
          child: contentWithResize,
        ),
      ),
    );
  }

  Widget _buildDirectResizeHandle({
    required Function(DragUpdateDetails) onPanUpdate,
    required SystemMouseCursor cursor,
  }) {
    return MouseRegion(
      cursor: cursor,
      onEnter: (_) {
        setState(() {
          isResizing = true;
          isHovered = true;
        });
        print("DEBUG: Entered resize handle - isResizing: true");
      },
      onExit: (_) {
        setState(() => isResizing = false);
        print("DEBUG: Exited resize handle - isResizing: false");
      },
      child: GestureDetector(
        onPanStart: (_) {
          setState(() => isResizing = true);
          print("DEBUG: Started resizing");
        },
        onPanEnd: (_) {
          print("DEBUG: Ended resizing");
        },
        onPanUpdate: onPanUpdate,
        child: Container(width: 40, height: 40, color: Colors.transparent),
      ),
    );
  }
}

extension ColorUtils on Color {
  Color brighten([double amount = 0.1]) {
    final hsl = HSLColor.fromColor(this);
    final adjustedLightness = (hsl.lightness + amount).clamp(0.0, 1.0);
    return hsl.withLightness(adjustedLightness).toColor();
  }

  Color darken([double amount = 0.1]) {
    final hsl = HSLColor.fromColor(this);
    final adjustedLightness = (hsl.lightness - amount).clamp(0.0, 1.0);
    return hsl.withLightness(adjustedLightness).toColor();
  }
}
