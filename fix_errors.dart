import "dart:io";

void main() {
  final dir = Directory("lib");
  final files = dir
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith(".dart"));

  for (final file in files) {
    String content = file.readAsStringSync();

    // Fix color!XX
    content = content.replaceAll(
      RegExp(r"color!10"),
      "color!.withOpacity(0.10)",
    );
    content = content.replaceAll(
      RegExp(r"color!12"),
      "color!.withOpacity(0.12)",
    );
    content = content.replaceAll(
      RegExp(r"color!30"),
      "color!.withOpacity(0.30)",
    );
    content = content.replaceAll(
      RegExp(r"color!54"),
      "color!.withOpacity(0.54)",
    );

    // Fix $1(color:
    content = content.replaceAll(RegExp(r"\$1\(color:"), "BorderSide(color:");

    file.writeAsStringSync(content);
  }
}
