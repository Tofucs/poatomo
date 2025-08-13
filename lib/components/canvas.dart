import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:io';

class PinnableItem {
  String id;
  Offset position;
  String? imagePath;
  String? text;
  Size size;

  PinnableItem({
    required this.id,
    required this.position,
    this.imagePath,
    this.text,
    this.size = const Size(200, 150),
  });
}

class Canvas extends StatefulWidget {
  final bool isClickThrough;

  const Canvas({Key? key, required this.isClickThrough}) : super(key: key);

  @override
  State<Canvas> createState() => _CanvasState();
}

class _CanvasState extends State<Canvas> {
  List<PinnableItem> items = [];
  String? dragItemId;

  @override
  void initState() {
    super.initState();
    _addSampleItems();
  }

  void _addSampleItems() {
    items.addAll([
      PinnableItem(
        id: '1',
        position: Offset(500, 150),
        text: 'Image Placeholder\n(Drop images here)',
        size: Size(200, 200),
      ),
    ]);
  }

  void _addItem(Offset position) {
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

  void _updateItemPosition(String id, Offset newPos) {
    setState(() {
      final item = items.firstWhere((item) => item.id == id);
      item.position = newPos;
    });
    print(
      "DEBUG: Item $id new position confirmed: ${items.firstWhere((item) => item.id == id).position}",
    );
  }

  void _removeItem(String id) {
    setState(() {
      items.removeWhere((item) => item.id == id);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isClickThrough) {
      return Stack(
        children: [
          // Render all pinboard items (display only, no interaction)
          ...items.map(
            (item) => DraggableContainer(
              key: ValueKey(item.id),
              item: item,
              isInteractive: false,
              onPositionChanged: (newPosition) =>
                  _updateItemPosition(item.id, newPosition),
              onDelete: () => _removeItem(item.id),
              onEdit: (newText) {
                setState(() {
                  item.text = newText;
                });
              },
            ),
          ),
        ],
      );
    }
    return GestureDetector(
      onTapDown: (details) {
        if (!widget.isClickThrough) {
          _addItem(details.localPosition);
        }
      },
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
                isInteractive: !widget.isClickThrough,
                onPositionChanged: (newPosition) =>
                    _updateItemPosition(item.id, newPosition),
                onDelete: () => _removeItem(item.id),
                onEdit: (newText) {
                  setState(() {
                    item.text = newText;
                  });
                },
              ),
            ),
          ],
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

  const DraggableContainer({
    Key? key,
    required this.item,
    required this.isInteractive,
    required this.onPositionChanged,
    required this.onDelete,
    required this.onEdit,
  }) : super(key: key);

  @override
  _DraggableContainerState createState() => _DraggableContainerState();
}

class _DraggableContainerState extends State<DraggableContainer> {
  bool isEditing = false;
  bool isHovered = false;
  late TextEditingController textController;

  @override
  void initState() {
    super.initState();
    textController = TextEditingController(text: widget.item.text ?? '');
  }

  @override
  void dispose() {
    textController.dispose();
    super.dispose();
  }

  Widget _buildImageWidget() {
    if (widget.item.imagePath != null &&
        File(widget.item.imagePath!).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.file(
          File(widget.item.imagePath!),
          width: widget.item.size.width,
          height: widget.item.size.height,
          fit: BoxFit.cover,
        ),
      );
    }
    return _buildTextWidget();
  }

  Widget _buildTextWidget() {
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
        color: const Color.fromARGB(117, 69, 60, 146),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isHovered
              ? const Color.fromARGB(255, 124, 46, 250)
              : const Color.fromARGB(255, 163, 123, 209),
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
          // Main content
          Center(
            child: Text(
              widget.item.text ?? '',
              style: TextStyle(color: Colors.black87, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ),

          // Delete button (only show when hovered and interactive)
          if (isHovered && widget.isInteractive)
            Positioned(
              top: -5,
              right: -5,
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
    Widget child = MouseRegion(
      onEnter: (_) => setState(() => isHovered = true),
      onExit: (_) => setState(() => isHovered = false),
      child: GestureDetector(
        onDoubleTap: widget.isInteractive
            ? () {
                setState(() => isEditing = true);
              }
            : null,
        child: widget.item.imagePath != null
            ? _buildImageWidget()
            : _buildTextWidget(),
      ),
    );

    if (!widget.isInteractive) {
      // When in click-through mode, just show the widget at its position
      return Positioned(
        left: widget.item.position.dx,
        top: widget.item.position.dy,
        child: child,
      );
    }

    // When interactive, make it draggable
    return Positioned(
      left: widget.item.position.dx,
      top: widget.item.position.dy,
      child: Draggable<PinnableItem>(
        data: widget.item,
        feedback: Opacity(
          opacity: 0.8,
          child: Material(color: Colors.transparent, child: _buildTextWidget()),
        ),
        childWhenDragging: Opacity(opacity: 0.3, child: child),
        child: child,
        onDragEnd: (details) {
          // Convert global position to local canvas position
          RenderBox? renderBox = context.findRenderObject() as RenderBox?;
          if (renderBox != null) {
            Offset localPosition = renderBox.globalToLocal(details.offset);
            widget.onPositionChanged(details.offset);
            print("DEBUG: - Global Position: ${details.offset}");
            print("DEBUG: - Converted to local position: $localPosition");
          }
        },
      ),
    );
  }
}
