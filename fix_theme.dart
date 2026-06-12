import "dart:io";

void main() {
  final dir = Directory("lib");
  final files = dir
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith(".dart") && !f.path.contains("main.dart"));

  for (final file in files) {
    String content = file.readAsStringSync();

    // Remove const before specific widgets/classes
    content = content.replaceAll(
      RegExp(
        r"const\s+(Color|BoxDecoration|Icon|Text|Center|Column|Row|Container|Padding|SizedBox|Align|Positioned|CircleAvatar|CircularProgressIndicator|BorderSide|TextStyle|Border|RoundedRectangleBorder|Center|Expanded|Flexible|Theme)\b",
      ),
      r"$1",
    );

    // Replace color literals
    content = content.replaceAll(
      RegExp(r"const\s+Color\(0xFF0F172A\)"),
      "Theme.of(context).scaffoldBackgroundColor",
    );
    content = content.replaceAll(
      RegExp(r"Color\(0xFF0F172A\)"),
      "Theme.of(context).scaffoldBackgroundColor",
    );

    content = content.replaceAll(
      RegExp(r"const\s+Color\(0xFF1E293B\)"),
      "Theme.of(context).cardColor",
    );
    content = content.replaceAll(
      RegExp(r"Color\(0xFF1E293B\)"),
      "Theme.of(context).cardColor",
    );

    content = content.replaceAll(
      RegExp(r"const\s+Color\(0xFF64748B\)"),
      "Theme.of(context).dividerColor",
    );
    content = content.replaceAll(
      RegExp(r"Color\(0xFF64748B\)"),
      "Theme.of(context).dividerColor",
    );

    content = content.replaceAll(
      RegExp(r"Colors\.white\.withOpacity"),
      "Theme.of(context).textTheme.bodyMedium!.color!.withOpacity",
    );
    content = content.replaceAll(
      RegExp(r"Colors\.white70"),
      "Theme.of(context).textTheme.bodyMedium!.color!.withOpacity(0.7)",
    );
    content = content.replaceAll(
      RegExp(r"Colors\.white24"),
      "Theme.of(context).textTheme.bodyMedium!.color!.withOpacity(0.24)",
    );
    content = content.replaceAll(
      RegExp(r"Colors\.white"),
      "Theme.of(context).textTheme.bodyMedium!.color!",
    );

    // Also remove any remaining const before arrays that might contain non-consts now
    content = content.replaceAll(RegExp(r"const\s+\["), "[");

    file.writeAsStringSync(content);
  }
}
