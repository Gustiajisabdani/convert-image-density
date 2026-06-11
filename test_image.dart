import 'package:image/image.dart' as img;
import 'dart:typed_data';

void main() {
  print("Creating a test image...");
  // Create a 10x10 RGB image
  final originalImage = img.Image(width: 10, height: 10, numChannels: 3);
  // Fill it with some color
  for (var pixel in originalImage) {
    pixel.r = 120;
    pixel.g = 150;
    pixel.b = 180;
  }

  print("Processing intensity layers...");
  for (int i = 0; i < 4; i++) {
    final int minRange = i * 64;
    final int maxRange = (i == 3) ? 255 : (i + 1) * 64 - 1;

    final layerImage = img.Image(width: originalImage.width, height: originalImage.height, numChannels: 4);
    for (final pixel in originalImage) {
      final int lum = (0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b).round();
      if (lum >= minRange && lum <= maxRange) {
        layerImage.setPixel(pixel.x, pixel.y, pixel);
      } else {
        layerImage.setPixelRgba(pixel.x, pixel.y, 0, 0, 0, 0);
      }
    }
    final tiffBytes = img.encodeTiff(layerImage);
    final pngBytes = img.encodePng(layerImage);
    print("Layer $i: tiff size=${tiffBytes.length}, png size=${pngBytes.length}");
  }

  print("Processing CMYK channels...");
  img.Image cImg = img.Image(width: originalImage.width, height: originalImage.height, numChannels: 4);
  img.Image mImg = img.Image(width: originalImage.width, height: originalImage.height, numChannels: 4);
  img.Image yImg = img.Image(width: originalImage.width, height: originalImage.height, numChannels: 4);
  img.Image kImg = img.Image(width: originalImage.width, height: originalImage.height, numChannels: 4);

  for (final pixel in originalImage) {
    double r = pixel.r / 255.0;
    double g = pixel.g / 255.0;
    double b = pixel.b / 255.0;

    double k = 1.0 - [r, g, b].reduce((a, b) => a > b ? a : b);
    double c = (k == 1.0) ? 0 : (1.0 - r - k) / (1.0 - k);
    double m = (k == 1.0) ? 0 : (1.0 - g - k) / (1.0 - k);
    double y = (k == 1.0) ? 0 : (1.0 - b - k) / (1.0 - k);

    cImg.setPixelRgba(pixel.x, pixel.y, 0, (255 * c).round(), (255 * c).round(), (255 * c).round());
    mImg.setPixelRgba(pixel.x, pixel.y, (255 * m).round(), 0, (255 * m).round(), (255 * m).round());
    yImg.setPixelRgba(pixel.x, pixel.y, (255 * y).round(), (255 * y).round(), 0, (255 * y).round());
    kImg.setPixelRgba(pixel.x, pixel.y, 0, 0, 0, (255 * k).round());
  }
  print("CMYK encoding...");
  final cBytes = img.encodePng(cImg);
  final mBytes = img.encodePng(mImg);
  final yBytes = img.encodePng(yImg);
  final kBytes = img.encodePng(kImg);
  print("CMYK sizes: c=${cBytes.length}, m=${mBytes.length}, y=${yBytes.length}, k=${kBytes.length}");
  print("Test completed successfully!");
}
