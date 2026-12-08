import 'dart:convert';
import 'dart:math' as math;

/// A minimal QR Code encoder (ISO/IEC 18004): UTF-8 text in byte mode at
/// error correction level M, the smallest version that fits, and the mask
/// with the lowest penalty. Enough to show a public key (#135) without a
/// package.
class QrCode {
  QrCode._(this.version, this.modules);

  /// 1 to 40.
  final int version;

  /// `modules[y][x]`, true for dark.
  final List<List<bool>> modules;

  int get size => modules.length;

  /// Encodes [text]. Throws [ArgumentError] when it is too long.
  factory QrCode.encode(String text) {
    final data = utf8.encode(text);
    for (var version = 1; version <= 40; version++) {
      final countBits = version <= 9 ? 8 : 16;
      final capacityBits = _dataCodewords(version) * 8;
      if (4 + countBits + data.length * 8 <= capacityBits) {
        return _build(version, _dataBits(data, countBits, capacityBits));
      }
    }
    throw ArgumentError('Too long for a QR code: ${data.length} bytes');
  }

  // Level M tables, indexed by version.
  static const _eccPerBlock = [
    -1, 10, 16, 26, 18, 24, 16, 18, 22, 22, 26, 30, 22, 22, 24, 24, 28, 28, //
    26, 26, 26, 26, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, 28, //
    28, 28, 28, 28, 28,
  ];
  static const _blocks = [
    -1, 1, 1, 1, 2, 2, 4, 4, 4, 5, 5, 5, 8, 9, 9, 10, 10, 11, 13, 14, 16, //
    17, 17, 18, 20, 21, 23, 25, 26, 28, 29, 31, 33, 35, 37, 38, 40, 43, 45, //
    47, 49,
  ];

  /// Level M in the format information.
  static const _formatEcl = 0;

  static int _rawModules(int version) {
    var result = (16 * version + 128) * version + 64;
    if (version >= 2) {
      final align = version ~/ 7 + 2;
      result -= (25 * align - 10) * align - 55;
      if (version >= 7) result -= 36;
    }
    return result;
  }

  static int _dataCodewords(int version) =>
      _rawModules(version) ~/ 8 - _eccPerBlock[version] * _blocks[version];

  /// Mode, length, data, terminator and padding, as codewords.
  static List<int> _dataBits(List<int> data, int countBits, int capacityBits) {
    final bits = <bool>[];
    void append(int value, int length) {
      for (var i = length - 1; i >= 0; i--) {
        bits.add((value >> i) & 1 == 1);
      }
    }

    append(0x4, 4); // byte mode
    append(data.length, countBits);
    for (final byte in data) {
      append(byte, 8);
    }
    append(0, math.min(4, capacityBits - bits.length));
    append(0, (8 - bits.length % 8) % 8);
    for (var pad = 0xEC; bits.length < capacityBits; pad ^= 0xEC ^ 0x11) {
      append(pad, 8);
    }
    return [
      for (var i = 0; i < bits.length; i += 8)
        [
          for (var j = 0; j < 8; j++) bits[i + j],
        ].fold<int>(0, (byte, bit) => byte << 1 | (bit ? 1 : 0)),
    ];
  }

  static QrCode _build(int version, List<int> data) {
    final size = version * 4 + 17;
    final modules = List.generate(size, (_) => List.filled(size, false));
    final function = List.generate(size, (_) => List.filled(size, false));
    void set(int x, int y, bool dark) {
      modules[y][x] = dark;
      function[y][x] = true;
    }

    // Timing patterns.
    for (var i = 0; i < size; i++) {
      set(6, i, i.isEven);
      set(i, 6, i.isEven);
    }
    // Finder patterns with separators.
    for (final (cx, cy) in [(3, 3), (size - 4, 3), (3, size - 4)]) {
      for (var dy = -4; dy <= 4; dy++) {
        for (var dx = -4; dx <= 4; dx++) {
          final x = cx + dx;
          final y = cy + dy;
          if (x < 0 || x >= size || y < 0 || y >= size) continue;
          final distance = math.max(dx.abs(), dy.abs());
          set(x, y, distance != 2 && distance != 4);
        }
      }
    }
    // Alignment patterns.
    final positions = _alignmentPositions(version, size);
    final last = positions.length - 1;
    for (var i = 0; i < positions.length; i++) {
      for (var j = 0; j < positions.length; j++) {
        if ((i == 0 && j == 0) ||
            (i == 0 && j == last) ||
            (i == last && j == 0)) {
          continue;
        }
        for (var dy = -2; dy <= 2; dy++) {
          for (var dx = -2; dx <= 2; dx++) {
            set(
              positions[i] + dx,
              positions[j] + dy,
              math.max(dx.abs(), dy.abs()) != 1,
            );
          }
        }
      }
    }
    _drawFormat(modules, function, 0);
    if (version >= 7) {
      var rem = version;
      for (var i = 0; i < 12; i++) {
        rem = (rem << 1) ^ ((rem >> 11) * 0x1F25);
      }
      final bits = version << 12 | rem;
      for (var i = 0; i < 18; i++) {
        final dark = (bits >> i) & 1 == 1;
        final a = size - 11 + i % 3;
        final b = i ~/ 3;
        set(a, b, dark);
        set(b, a, dark);
      }
    }

    // Codewords, zig-zagging up and down two columns at a time.
    final codewords = _withErrorCorrection(version, data);
    var bit = 0;
    for (var right = size - 1; right >= 1; right -= 2) {
      if (right == 6) right = 5;
      for (var vert = 0; vert < size; vert++) {
        for (var j = 0; j < 2; j++) {
          final x = right - j;
          final upward = (right + 1) & 2 == 0;
          final y = upward ? size - 1 - vert : vert;
          if (!function[y][x] && bit < codewords.length * 8) {
            modules[y][x] = (codewords[bit >> 3] >> (7 - (bit & 7))) & 1 == 1;
            bit++;
          }
        }
      }
    }

    // Pick the mask with the lowest penalty.
    var bestMask = 0;
    var bestPenalty = -1;
    for (var mask = 0; mask < 8; mask++) {
      _applyMask(modules, function, mask);
      _drawFormat(modules, function, mask);
      final penalty = _penalty(modules);
      if (bestPenalty < 0 || penalty < bestPenalty) {
        bestMask = mask;
        bestPenalty = penalty;
      }
      _applyMask(modules, function, mask); // undo
    }
    _applyMask(modules, function, bestMask);
    _drawFormat(modules, function, bestMask);
    return QrCode._(version, modules);
  }

  static List<int> _alignmentPositions(int version, int size) {
    if (version == 1) return const [];
    final count = version ~/ 7 + 2;
    final step = (version * 8 + count * 3 + 5) ~/ (count * 4 - 4) * 2;
    final result = <int>[6];
    for (var pos = size - 7; result.length < count; pos -= step) {
      result.insert(1, pos);
    }
    return result;
  }

  static void _drawFormat(
    List<List<bool>> modules,
    List<List<bool>> function,
    int mask,
  ) {
    final size = modules.length;
    final data = _formatEcl << 3 | mask;
    var rem = data;
    for (var i = 0; i < 10; i++) {
      rem = (rem << 1) ^ ((rem >> 9) * 0x537);
    }
    final bits = (data << 10 | rem) ^ 0x5412;
    bool bitAt(int i) => (bits >> i) & 1 == 1;
    void set(int x, int y, bool dark) {
      modules[y][x] = dark;
      function[y][x] = true;
    }

    for (var i = 0; i <= 5; i++) {
      set(8, i, bitAt(i));
    }
    set(8, 7, bitAt(6));
    set(8, 8, bitAt(7));
    set(7, 8, bitAt(8));
    for (var i = 9; i < 15; i++) {
      set(14 - i, 8, bitAt(i));
    }
    for (var i = 0; i < 8; i++) {
      set(size - 1 - i, 8, bitAt(i));
    }
    for (var i = 8; i < 15; i++) {
      set(8, size - 15 + i, bitAt(i));
    }
    set(8, size - 8, true); // always dark
  }

  static List<int> _withErrorCorrection(int version, List<int> data) {
    final blockCount = _blocks[version];
    final eccLength = _eccPerBlock[version];
    final rawCodewords = _rawModules(version) ~/ 8;
    final shortBlocks = blockCount - rawCodewords % blockCount;
    final shortLength = rawCodewords ~/ blockCount;
    final divisor = _reedSolomonDivisor(eccLength);

    final blocks = <List<int>>[];
    var offset = 0;
    for (var i = 0; i < blockCount; i++) {
      final length = shortLength - eccLength + (i < shortBlocks ? 0 : 1);
      final block = data.sublist(offset, offset + length);
      offset += length;
      final ecc = _reedSolomonRemainder(block, divisor);
      if (i < shortBlocks) block.add(0); // placeholder, skipped below
      blocks.add([...block, ...ecc]);
    }

    final result = <int>[];
    for (var i = 0; i < blocks[0].length; i++) {
      for (var j = 0; j < blocks.length; j++) {
        if (i != shortLength - eccLength || j >= shortBlocks) {
          result.add(blocks[j][i]);
        }
      }
    }
    return result;
  }

  static List<int> _reedSolomonDivisor(int degree) {
    final result = List.filled(degree, 0)..[degree - 1] = 1;
    var root = 1;
    for (var i = 0; i < degree; i++) {
      for (var j = 0; j < degree; j++) {
        result[j] = _multiply(result[j], root);
        if (j + 1 < degree) result[j] ^= result[j + 1];
      }
      root = _multiply(root, 0x02);
    }
    return result;
  }

  static List<int> _reedSolomonRemainder(List<int> data, List<int> divisor) {
    final result = List.filled(divisor.length, 0, growable: true);
    for (final byte in data) {
      final factor = byte ^ result.removeAt(0);
      result.add(0);
      for (var i = 0; i < result.length; i++) {
        result[i] ^= _multiply(divisor[i], factor);
      }
    }
    return result;
  }

  /// Multiplication in GF(2^8) modulo x^8 + x^4 + x^3 + x^2 + 1.
  static int _multiply(int x, int y) {
    var z = 0;
    for (var i = 7; i >= 0; i--) {
      z = ((z << 1) ^ ((z >> 7) * 0x11D)) & 0xFF;
      z ^= ((y >> i) & 1) * x;
    }
    return z;
  }

  static void _applyMask(
    List<List<bool>> modules,
    List<List<bool>> function,
    int mask,
  ) {
    final size = modules.length;
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        if (function[y][x]) continue;
        final invert = switch (mask) {
          0 => (x + y) % 2 == 0,
          1 => y % 2 == 0,
          2 => x % 3 == 0,
          3 => (x + y) % 3 == 0,
          4 => (x ~/ 3 + y ~/ 2) % 2 == 0,
          5 => x * y % 2 + x * y % 3 == 0,
          6 => (x * y % 2 + x * y % 3) % 2 == 0,
          _ => ((x + y) % 2 + x * y % 3) % 2 == 0,
        };
        if (invert) modules[y][x] = !modules[y][x];
      }
    }
  }

  static int _penalty(List<List<bool>> modules) {
    final size = modules.length;
    var penalty = 0;
    bool at(int x, int y, bool rows) => rows ? modules[y][x] : modules[x][y];

    for (final rows in [true, false]) {
      for (var a = 0; a < size; a++) {
        // Runs of five or more.
        var run = 1;
        for (var b = 1; b < size; b++) {
          if (at(b, a, rows) == at(b - 1, a, rows)) {
            run++;
            if (run == 5) {
              penalty += 3;
            } else if (run > 5) {
              penalty++;
            }
          } else {
            run = 1;
          }
        }
        // Finder-like patterns: 1011101 with four light modules on a side.
        for (var b = 0; b + 10 < size; b++) {
          final window = [for (var k = 0; k < 11; k++) at(b + k, a, rows)];
          const first = [
            true, false, true, true, true, false, true, //
            false, false, false, false,
          ];
          const second = [
            false, false, false, false, //
            true, false, true, true, true, false, true,
          ];
          bool matches(List<bool> pattern) {
            for (var k = 0; k < 11; k++) {
              if (window[k] != pattern[k]) return false;
            }
            return true;
          }

          if (matches(first)) penalty += 40;
          if (matches(second)) penalty += 40;
        }
      }
    }
    // 2x2 blocks.
    for (var y = 0; y < size - 1; y++) {
      for (var x = 0; x < size - 1; x++) {
        final color = modules[y][x];
        if (color == modules[y][x + 1] &&
            color == modules[y + 1][x] &&
            color == modules[y + 1][x + 1]) {
          penalty += 3;
        }
      }
    }
    // Balance of dark and light.
    var dark = 0;
    for (final row in modules) {
      for (final module in row) {
        if (module) dark++;
      }
    }
    final total = size * size;
    final k = ((dark * 20 - total * 10).abs() + total - 1) ~/ total - 1;
    penalty += k * 10;
    return penalty;
  }
}
