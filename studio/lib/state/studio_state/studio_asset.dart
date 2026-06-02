// StudioAsset — the immutable data shape for a single asset in the
// user's library. Lives in its own file because both the
// AssetsController (CRUD) and the request layer (serialization to
// JSON for the agent) need to know the type.

class StudioAsset {
  final String id;
  final String type;
  final String name;
  final int width;
  final int height;
  final String description;

  const StudioAsset({
    required this.id,
    required this.type,
    required this.name,
    this.width = 512,
    this.height = 512,
    this.description = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'name': name,
        'width': width,
        'height': height,
        'description': description,
      };
}
