// StudioAsset — the immutable data shape for a single asset in the
// user's library. Lives in its own file because both the
// AssetsController (CRUD) and the request layer (serialization to
// JSON for the agent) need to know the type.

class StudioAsset {
  final String id;
  final String type;

  /// On-disk filename, e.g. "logo.png". Kept separate from [label]
  /// so the user-facing name is decoupled from the source filename.
  final String name;

  /// Human-facing name shown in the asset list. Editable through the
  /// asset editor popup.
  final String label;

  /// Absolute path to the source image. Used by the asset tile to
  /// render the thumbnail. Null for assets that don't have a backing
  /// file (e.g. seeded placeholders).
  final String? filePath;

  final int width;
  final int height;
  final String description;

  const StudioAsset({
    required this.id,
    required this.type,
    required this.name,
    this.label = '',
    this.filePath,
    this.width = 512,
    this.height = 512,
    this.description = '',
  });

  StudioAsset copyWith({
    String? name,
    String? label,
    String? filePath,
    int? width,
    int? height,
    String? description,
  }) {
    return StudioAsset(
      id: id,
      type: type,
      name: name ?? this.name,
      label: label ?? this.label,
      filePath: filePath ?? this.filePath,
      width: width ?? this.width,
      height: height ?? this.height,
      description: description ?? this.description,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'name': name,
        'width': width,
        'height': height,
        'description': description,
      };
}
