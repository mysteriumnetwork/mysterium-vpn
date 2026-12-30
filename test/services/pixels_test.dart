// ignore_for_file: implementation_imports
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:installed_apps/src/pixels.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Flutter shows the file as Windows drew it', () async {
    // The bottom row first, each pixel as blue, green, red and alpha.
    final pixels = Pixels(
      2,
      2,
      Uint8List.fromList([
        ...[0, 0, 255, 255], ...[0, 0, 0, 0], //
        ...[51, 0, 0, 51], ...[0, 255, 0, 255], //
      ]),
    );

    final codec = await instantiateImageCodec(pixels.toBitmapFile());
    final image = (await codec.getNextFrame()).image;
    final shown = await image.toByteData(format: ImageByteFormat.rawStraightRgba);

    expect((image.width, image.height), (2, 2));
    expect(shown!.buffer.asUint8List(), [
      ...[0, 0, 255, 51], ...[0, 255, 0, 255], //
      ...[255, 0, 0, 255], ...[0, 0, 0, 0], //
    ]);
  });

  group('isFramed', () {
    /// An icon of 8 x 8 with [edge] and [inside] for the alpha of its pixels.
    Pixels icon({required int edge, required int inside}) => Pixels(
      8,
      8,
      Uint8List.fromList([
        for (var y = 0; y < 8; y++)
          for (var x = 0; x < 8; x++) ...[
            0, 0, 0, //
            if (x % 7 == 0 || y % 7 == 0) edge else inside,
          ],
      ]),
    );

    test('knows the faint line of Windows', () {
      expect(icon(edge: 40, inside: 0).isFramed, isTrue);
      expect(icon(edge: 40, inside: 255).isFramed, isTrue);
    });

    test('not an icon that fills its room, or leaves some', () {
      expect(icon(edge: 255, inside: 255).isFramed, isFalse);
      expect(icon(edge: 0, inside: 255).isFramed, isFalse);
    });

    test('nor a line with a gap', () {
      final pixels = icon(edge: 40, inside: 0);
      pixels.data[3] = 0;
      expect(pixels.isFramed, isFalse);
    });
  });
}
