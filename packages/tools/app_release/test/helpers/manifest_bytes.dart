import 'dart:convert';

/// Encodes [value] as a varint of protocol buffers.
List<int> varint(int value) {
  final bytes = <int>[];
  var rest = value;
  while (rest >= 0x80) {
    bytes.add((rest & 0x7f) | 0x80);
    rest >>= 7;
  }
  return bytes..add(rest);
}

/// A length-delimited field of protocol buffers.
List<int> lengthDelimited(int field, List<int> value) => [
  ...varint(field << 3 | 2),
  ...varint(value.length),
  ...value,
];

/// A string field.
List<int> stringField(int field, String value) =>
    lengthDelimited(field, utf8.encode(value));

/// An `XmlAttribute` field of an `XmlElement`.
List<int> attribute(String name, String value, {String namespace = ''}) =>
    lengthDelimited(4, [
      if (namespace.isNotEmpty) ...stringField(1, namespace),
      ...stringField(2, name),
      ...stringField(3, value),
    ]);

/// The namespace of the Android attributes.
const androidNamespace = 'http://schemas.android.com/apk/res/android';

/// An `XmlNode` with [element] as its element.
List<int> manifest(List<int> element) => lengthDelimited(1, element);

/// The manifest of an app bundle whose package is [packageName].
List<int> manifestOf(String packageName) => manifest([
  ...stringField(3, 'manifest'),
  ...attribute('package', packageName),
]);
