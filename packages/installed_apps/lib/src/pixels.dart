import 'dart:typed_data';

/// An image as Windows has it in memory.
class Pixels {
  const Pixels(this.width, this.height, this.data);

  final int width;
  final int height;

  /// Blue, green, red and alpha, the colors multiplied by the alpha, from the bottom row up.
  final Uint8List data;

  /// Whether there is a faint line all around. Windows puts it around an icon that has nothing as
  /// large as was asked for, and leaves the icon small.
  bool get isFramed {
    bool isFaint(int x, int y) {
      final alpha = data[(y * width + x) * 4 + 3];
      return alpha > 0 && alpha < 0x40;
    }

    return Iterable<int>.generate(width).every((x) => isFaint(x, 0) && isFaint(x, height - 1)) &&
        Iterable<int>.generate(height).every((y) => isFaint(0, y) && isFaint(width - 1, y));
  }

  /// A file that Flutter can show, transparency included.
  Uint8List toBitmapFile() {
    const infoSize = 124; // BITMAPV5HEADER, as the short one knows no alpha
    const pixelsAt = 14 + infoSize;
    final file = Uint8List(pixelsAt + data.length);
    final header = ByteData.sublistView(file)..setUint16(0, 0x424d);
    void set(int offset, int value) => header.setUint32(offset, value, Endian.little);
    set(2, file.length);
    set(10, pixelsAt);
    set(14, infoSize);
    set(18, width);
    set(22, height);
    set(26, 1 | 32 << 16); // a plane of 32 bits per pixel
    set(30, 3); // BI_BITFIELDS: where the colors are follows
    set(34, data.length);
    set(54, 0x00ff0000);
    set(58, 0x0000ff00);
    set(62, 0x000000ff);
    set(66, 0xff000000);
    set(70, 0x73524742); // sRGB

    for (var i = 0; i < data.length; i += 4) {
      final alpha = data[i + 3];
      for (var color = i; color < i + 3; color++) {
        // The file has the colors as they are.
        file[pixelsAt + color] = alpha == 0 ? 0 : (data[color] * 255 ~/ alpha).clamp(0, 255);
      }
      file[pixelsAt + i + 3] = alpha;
    }
    return file;
  }
}
