import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;

void main() {
  runApp(const ImageMapperApp());
}

class ImageMapperApp extends StatelessWidget {
  const ImageMapperApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Intensity Image Mapper',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF607D8B)), // blueGrey
        useMaterial3: true,
      ),
      home: const ImageMapperHome(),
    );
  }
}

class ImageMapperHome extends StatefulWidget {
  const ImageMapperHome({super.key});

  @override
  State<ImageMapperHome> createState() => _ImageMapperHomeState();
}

class _ImageMapperHomeState extends State<ImageMapperHome> {
  File? _selectedImage;
  List<LayerResult> _intensityLayers = [];
  bool _isProcessing = false;
  double _progress = 0.0;
  String? _statusMessage;

  // Visibility States for 4 Intensity Levels
  List<bool> _showIntensity = [true, true, true, true];

  Future<void> _pickImage() async {
    FilePickerResult? result = await FilePicker.pickFiles(type: FileType.image);
    if (result != null && result.files.single.path != null) {
      setState(() {
        _selectedImage = File(result.files.single.path!);
        _intensityLayers = [];
        _progress = 0.0;
        _statusMessage = "Image selected: ${p.basename(_selectedImage!.path)}";
      });
    }
  }

  Future<void> _processImage() async {
    if (_selectedImage == null) return;
    setState(() {
      _isProcessing = true;
      _progress = 0.0;
      _statusMessage = "Decoding image...";
    });

    try {
      final bytes = await _selectedImage!.readAsBytes();
      final originalImage = img.decodeImage(bytes);
      if (originalImage == null) throw Exception("Could not decode image");

      List<LayerResult> intensityResults = [];
      for (int i = 0; i < 4; i++) {
        final int minRange = i * 64;
        final int maxRange = (i == 3) ? 255 : (i + 1) * 64 - 1;
        
        if (!mounted) return;
        setState(() {
          _statusMessage = "Processing Level Layer ${i + 1}...";
          _progress = (i / 4); 
        });

        // Use RGBA (4 channels) for transparency
        final layerImage = img.Image(width: originalImage.width, height: originalImage.height, numChannels: 4);
        for (final pixel in originalImage) {
          final int lum = (0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b).round();
          if (lum >= minRange && lum <= maxRange) {
            layerImage.setPixel(pixel.x, pixel.y, pixel);
          } else {
            layerImage.setPixelRgba(pixel.x, pixel.y, 0, 0, 0, 0);
          }
        }
        intensityResults.add(LayerResult(
          name: "Level $minRange-$maxRange",
          tiffBytes: Uint8List.fromList(img.encodeTiff(layerImage)),
          displayBytes: Uint8List.fromList(img.encodePng(layerImage)),
        ));
      }

      setState(() {
        _intensityLayers = intensityResults;
        _progress = 1.0;
        _isProcessing = false;
        _statusMessage = "Conversion complete!";
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _isProcessing = false; _statusMessage = "Error: $e"; });
    }
  }

  // Opens a full-screen zoomable view
  void _openZoomView(Widget content, String title) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        backgroundColor: const Color(0xFF212121), // Dark background for zoom
        body: Center(
          child: InteractiveViewer(
            panEnabled: true,
            boundaryMargin: const EdgeInsets.all(100),
            minScale: 0.1,
            maxScale: 10,
            child: content,
          ),
        ),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Intensity Mapper Pro')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(children: [
              Expanded(child: ElevatedButton.icon(onPressed: _isProcessing ? null : _pickImage, icon: const Icon(Icons.image), label: const Text('Import'))),
              const SizedBox(width: 10),
              Expanded(child: ElevatedButton.icon(onPressed: _selectedImage == null || _isProcessing ? null : _processImage, icon: const Icon(Icons.bolt), label: const Text('Convert'))),
            ]),
            if (_statusMessage != null) ...[
              const SizedBox(height: 10),
              Text(_statusMessage!, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF607D8B))),
            ],
            if (_selectedImage != null && !_isProcessing && _progress == 0) ...[
              const SizedBox(height: 10),
              Container(
                height: 150,
                decoration: BoxDecoration(border: Border.all(color: const Color(0xFF9E9E9E)), borderRadius: BorderRadius.circular(8)),
                child: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(_selectedImage!, fit: BoxFit.contain)),
              ),
            ],
            if (_isProcessing || _progress > 0) ...[
              const SizedBox(height: 10),
              LinearProgressIndicator(value: _progress),
              if (_isProcessing) Text("${(_progress * 100).toInt()}% - $_statusMessage"),
            ],
            const Divider(height: 40),
            if (_intensityLayers.isNotEmpty) ...[
              const Row(
                children: [
                  Icon(Icons.zoom_in, size: 18),
                  SizedBox(width: 8),
                  Text("Merged Intensity Preview (Zoomable)", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ],
              ),
              const SizedBox(height: 10),
              _buildIntensityPreview(),
              const SizedBox(height: 20),
            ],
            const Text("Intensity Layers (TIFF)", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const Divider(),
            _buildIntensityList(),
          ],
        ),
      ),
    );
  }

  Widget _buildIntensityPreview() {
    // Build the stack that will be used in both preview and zoom view
    Widget mergedStack = Stack(
      children: [
        for (int i = 0; i < _intensityLayers.length; i++)
          if (_showIntensity[i])
            Image.memory(_intensityLayers[i].displayBytes, fit: BoxFit.contain),
      ],
    );

    return Column(
      children: [
        GestureDetector(
          onTap: () => _openZoomView(mergedStack, "Merged View"),
          child: Container(
            height: 350,
            width: double.infinity,
            decoration: BoxDecoration(
              color: const Color(0xFFE0E0E0),
              border: Border.all(color: const Color(0xFFBDBDBD)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                children: [
                  const Center(child: Text("Tap to Fullscreen", style: TextStyle(color: Color(0xFF9E9E9E)))),
                  InteractiveViewer(
                    panEnabled: true,
                    minScale: 0.5,
                    maxScale: 5,
                    child: mergedStack,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 15),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFF5F5F5),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (int i = 0; i < 4; i++)
                _layerToggle("Lvl ${i+1}", _showIntensity[i], const Color(0xFF607D8B), (v) => setState(() => _showIntensity[i] = v)),
            ],
          ),
        )
      ],
    );
  }

  Widget _layerToggle(String label, bool value, Color activeColor, Function(bool) onChanged) {
    return InkWell(
      onTap: () => onChanged(!value),
      child: Column(
        children: [
          Icon(value ? Icons.visibility : Icons.visibility_off, color: value ? activeColor : const Color(0xFF9E9E9E)),
          Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: value ? activeColor : const Color(0xFF9E9E9E), fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildIntensityList() {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _intensityLayers.length,
      itemBuilder: (context, index) {
        final layer = _intensityLayers[index];
        return Card(
          elevation: 0,
          margin: const EdgeInsets.symmetric(vertical: 4),
          shape: RoundedRectangleBorder(side: const BorderSide(color: Color(0xFFEEEEEE)), borderRadius: BorderRadius.circular(8)),
          child: ListTile(
            leading: GestureDetector(
              onTap: () => _openZoomView(Image.memory(layer.displayBytes), layer.name),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Image.memory(layer.displayBytes, width: 45, height: 45, fit: BoxFit.cover),
              ),
            ),
            title: Text(layer.name, style: const TextStyle(fontSize: 14)),
            trailing: const Icon(Icons.zoom_in_map, size: 20),
            onTap: () => _openZoomView(Image.memory(layer.displayBytes), layer.name),
          ),
        );
      },
    );
  }
}

class LayerResult {
  final String name;
  final Uint8List tiffBytes;
  final Uint8List displayBytes;
  LayerResult({required this.name, required this.tiffBytes, required this.displayBytes});
}
