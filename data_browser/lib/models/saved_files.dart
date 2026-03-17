class SavedFile {
  final String path;
  final String type; 
  final DateTime savedAt;

  SavedFile({required this.path, required this.type, required this.savedAt});

  Map<String, dynamic> toJson() => {
        "path": path,
        "type": type,
        "savedAt": savedAt.toIso8601String(),
      };

  factory SavedFile.fromJson(Map<String, dynamic> json) => SavedFile(
        path: json['path'],
        type: json['type'],
        savedAt: DateTime.parse(json['savedAt']),
      );
}
