import 'dart:convert';

import '../release_exception.dart';

/// {@template app_release.AndroidManifest}
/// The `AndroidManifest.xml` of an Android App Bundle.
///
/// An app bundle keeps the manifest as an `XmlNode` message of the protocol
/// buffers of aapt2 (`Resources.proto`), not as XML text. Only the fields
/// that lead to the attributes of the root element are read:
///
/// - `XmlNode.element` (1)
/// - `XmlElement.name` (3) and `XmlElement.attribute` (4)
/// - `XmlAttribute.namespace_uri` (1), `name` (2), and `value` (3)
/// {@endtemplate}
final class AndroidManifest {
  /// {@macro app_release.AndroidManifest}
  const new(this.bytes);

  /// The manifest as it is stored in the app bundle.
  final List<int> bytes;

  /// The `package` of the root `manifest` element.
  String get packageName {
    final element = _fields(bytes)[1]?.firstOrNull;
    if (element == null) {
      throw const ReleaseException('The manifest has no root element.');
    }
    final fields = _fields(element);
    final name = fields[3]?.firstOrNull;
    if (name == null || utf8.decode(name) != 'manifest') {
      throw const ReleaseException('The root element is not manifest.');
    }
    for (final attribute in fields[4] ?? const <List<int>>[]) {
      final attributeFields = _fields(attribute);
      final namespace = attributeFields[1]?.firstOrNull ?? const [];
      final attributeName = attributeFields[2]?.firstOrNull ?? const [];
      final value = attributeFields[3]?.firstOrNull;
      final isPackage =
          namespace.isEmpty && utf8.decode(attributeName) == 'package';
      if (isPackage && value != null) {
        return utf8.decode(value);
      }
    }
    throw const ReleaseException('The manifest has no package.');
  }

  /// The length-delimited fields of the message in [bytes] by their numbers.
  /// Fields of other wire types are skipped.
  static Map<int, List<List<int>>> _fields(List<int> bytes) {
    final fields = <int, List<List<int>>>{};
    var offset = 0;

    int readVarint() {
      var result = 0;
      var shift = 0;
      while (true) {
        if (offset >= bytes.length) {
          throw const ReleaseException('The manifest is cut off.');
        }
        final byte = bytes[offset++];
        result |= (byte & 0x7f) << shift;
        if (byte & 0x80 == 0) {
          return result;
        }
        shift += 7;
      }
    }

    while (offset < bytes.length) {
      final key = readVarint();
      final fieldNumber = key >> 3;
      switch (key & 0x7) {
        case 0:
          readVarint();
        case 1:
          offset += 8;
        case 2:
          final length = readVarint();
          if (offset + length > bytes.length) {
            throw const ReleaseException('The manifest is cut off.');
          }
          (fields[fieldNumber] ??= []).add(
            bytes.sublist(offset, offset + length),
          );
          offset += length;
        case 5:
          offset += 4;
        case final wireType:
          throw ReleaseException(
            'The manifest has a field of the unknown wire type $wireType.',
          );
      }
    }
    return fields;
  }
}
