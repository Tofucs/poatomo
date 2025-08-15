import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_acrylic/flutter_acrylic.dart';
import 'dart:ui';

class SettingsOverlay extends StatefulWidget {
  final Color mainColor;
  final Function(Color) onColorChanged;
  final VoidCallback onClose;
  final Function(LogicalKeyboardKey) onImageKeybindChanged;

  const SettingsOverlay({
    Key? key,
    required this.mainColor,
    required this.onColorChanged,
    required this.onClose,
    required this.onImageKeybindChanged,
  }) : super(key: key);

  @override
  State<SettingsOverlay> createState() => _SettingsOverlayState();
}

class _SettingsOverlayState extends State<SettingsOverlay> {
  late double hue;
  late double saturation;
  late double lightness;
  late double opacity;
  LogicalKeyboardKey imageKeybind = LogicalKeyboardKey.keyI;
  bool testbool1 = false;

  @override
  void initState() {
    super.initState();
    initializeColorValues();
    setupAcrylicEffect();
  }

  void initializeColorValues() {
    HSLColor hslColor = HSLColor.fromColor(widget.mainColor);
    hue = hslColor.hue;
    saturation = hslColor.saturation;
    lightness = hslColor.lightness;
    opacity = widget.mainColor.a;
  }

  Future<void> setupAcrylicEffect() async {
    await Window.setEffect(
      effect: WindowEffect.acrylic,
      color: const Color.fromARGB(45, 255, 255, 255),
    );
  }

  void _updateColor() {
    Color newColor = HSLColor.fromAHSL(
      opacity,
      hue,
      saturation,
      lightness,
    ).toColor();
    widget.onColorChanged(newColor);
  }

  @override
  void dispose() {
    _restoreTransparentEffect();
    super.dispose();
  }

  Future<void> _restoreTransparentEffect() async {
    await Window.setEffect(
      effect: WindowEffect.transparent,
      color: Colors.transparent,
    );
  }

  @override
  Widget build(BuildContext context) {
    Color currentColor = HSLColor.fromAHSL(
      opacity,
      hue,
      saturation,
      lightness,
    ).toColor();

    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(color: Colors.black.withAlpha(100)),
              ),
            ),
          ),
          Positioned(
            top: 20,
            right: 20,
            child: Container(
              width: 300,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // header
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Spacer(),
                        IconButton(
                          onPressed: widget.onClose,
                          icon: Icon(
                            Icons.close,
                            size: 18,
                            color: Colors.white,
                          ),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.white.withAlpha(20),
                            shape: CircleBorder(),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 10),
                  Divider(height: 1, color: Colors.white.withAlpha(50)),
                  SizedBox(height: 20),

                  // color customizer
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          height: 60,
                          decoration: BoxDecoration(
                            color: currentColor,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.3),
                              width: 1,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              'Preview Color',
                              style: TextStyle(
                                color: currentColor.computeLuminance() > 0.5
                                    ? Colors.black
                                    : Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),

                        SizedBox(height: 16),

                        // Hue slider
                        _buildSlider(
                          label: 'Hue',
                          value: hue,
                          max: 360,
                          onChanged: (value) {
                            setState(() {
                              hue = value;
                              _updateColor();
                            });
                          },
                          color: HSLColor.fromAHSL(
                            1.0,
                            hue,
                            1.0,
                            0.5,
                          ).toColor(),
                        ),

                        // Saturation slider
                        _buildSlider(
                          label: 'Saturation',
                          value: saturation,
                          max: 1,
                          onChanged: (value) {
                            setState(() {
                              saturation = value;
                              _updateColor();
                            });
                          },
                          color: HSLColor.fromAHSL(
                            1.0,
                            hue,
                            saturation,
                            0.5,
                          ).toColor(),
                        ),

                        // Lightness slider
                        _buildSlider(
                          label: 'Lightness',
                          value: lightness,
                          max: 1,
                          onChanged: (value) {
                            setState(() {
                              lightness = value;
                              _updateColor();
                            });
                          },
                          color: HSLColor.fromAHSL(
                            1.0,
                            hue,
                            saturation,
                            lightness,
                          ).toColor(),
                        ),

                        // Opacity slider
                        _buildSlider(
                          label: 'Opacity',
                          value: opacity,
                          max: 1,
                          onChanged: (value) {
                            setState(() {
                              opacity = value;
                              _updateColor();
                            });
                          },
                          color: currentColor,
                        ),
                      ],
                    ),
                  ),

                  Divider(height: 1, color: Colors.white.withAlpha(50)),

                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Add Image Keybind',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.9),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () async {
                            LogicalKeyboardKey? pickedKey =
                                await showDialog<LogicalKeyboardKey>(
                                  context: context,
                                  builder: (context) {
                                    LogicalKeyboardKey? tempKey;
                                    return AlertDialog(
                                      title: Text(
                                        'Press a key for "Add Image"',
                                      ),
                                      content: RawKeyboardListener(
                                        focusNode: FocusNode()..requestFocus(),
                                        onKey: (event) {
                                          if (event is RawKeyDownEvent) {
                                            tempKey = event.logicalKey;
                                            Navigator.of(context).pop(tempKey);
                                          }
                                        },
                                        child: Container(
                                          height: 60,
                                          alignment: Alignment.center,
                                          child: Text('Waiting for key...'),
                                        ),
                                      ),
                                    );
                                  },
                                );
                            if (pickedKey != null) {
                              setState(() {
                                imageKeybind = pickedKey;
                              });
                              widget.onImageKeybindChanged(pickedKey);
                            }
                          },
                          child: Text('Change'),
                        ),
                        SizedBox(width: 8),
                        Text(
                          imageKeybind.debugName ?? '',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),

                  Divider(height: 1, color: Colors.white.withAlpha(50)),

                  buildCheckbox(
                    label: 'Your Setting Name',
                    value: testbool1,
                    onChanged: (newValue) {
                      setState(() {
                        testbool1 = newValue;
                      });
                    },
                    activeColor: currentColor,
                  ),

                  Divider(height: 1, color: Colors.white.withAlpha(50)),

                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      "More settings coming soon...",
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlider({
    required String label,
    required double value,
    required double max,
    required ValueChanged<double> onChanged,
    required Color color,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.9),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                max == 1 ? '${(value * 100).toInt()}%' : '${value.toInt()}°',
                style: TextStyle(
                  color: Colors.white.withAlpha(180),
                  fontSize: 12,
                ),
              ),
            ],
          ),
          SizedBox(height: 4),
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: color,
              inactiveTrackColor: Colors.white.withAlpha(50),
              overlayColor: const Color.fromARGB(
                255,
                224,
                224,
                224,
              ).withAlpha(50),
              trackHeight: 4,
              thumbShape: RoundSliderThumbShape(
                enabledThumbRadius: 8,
                disabledThumbRadius: 6,
              ),
              thumbColor: Colors.white70,
            ),
            child: Slider(value: value, max: max, onChanged: onChanged),
          ),
        ],
      ),
    );
  }

  Widget buildCheckbox({
    required String label,
    required bool value,
    required Function(bool) onChanged,
    required Color? activeColor,
    Color? textColor,
    double? fontSize,
  }) {
    return Padding(
      padding: EdgeInsets.all(8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: textColor ?? Colors.white.withOpacity(0.9),
                fontSize: fontSize ?? 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

          Theme(
            data: ThemeData(
              checkboxTheme: CheckboxThemeData(
                fillColor: MaterialStateProperty.resolveWith((states) {
                  if (states.contains(MaterialState.selected)) {
                    return activeColor ?? Colors.blue;
                  }
                  return Colors.transparent;
                }),
                checkColor: MaterialStateProperty.all(Colors.white),
                side: BorderSide(color: Colors.white.withAlpha(50), width: 2),
              ),
            ),
            child: Checkbox(
              value: value,
              onChanged: (newValue) => onChanged(newValue ?? false),
              activeColor: activeColor ?? Colors.green,
            ),
          ),
        ],
      ),
    );
  }
}
