/// One image of a product or post gallery.
class GalleryImage {
  const GalleryImage({required this.id, required this.url, this.position = 0});

  factory GalleryImage.fromJson(Map<String, dynamic> json) {
    return GalleryImage(
      id: json['id'] as int,
      url: json['url'] as String,
      position: json['position'] as int? ?? 0,
    );
  }

  final int id;
  final String url;
  final int position;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GalleryImage &&
          other.id == id &&
          other.url == url &&
          other.position == position);

  @override
  int get hashCode => Object.hash(id, url, position);
}

/// Parses the backend `images` list, sorted by (position, id).
List<GalleryImage> parseGalleryImages(Object? raw) {
  if (raw is! List) return [];
  final images = <GalleryImage>[
    for (final entry in raw)
      if (entry is Map && entry['id'] is int && entry['url'] is String)
        GalleryImage.fromJson(Map<String, dynamic>.from(entry)),
  ];
  images.sort((a, b) {
    final byPosition = a.position.compareTo(b.position);
    return byPosition != 0 ? byPosition : a.id.compareTo(b.id);
  });
  return images;
}

/// Gallery urls, falling back to the single legacy image.
List<String> galleryImageUrls(List<GalleryImage> images, String? imageUrl) {
  if (images.isNotEmpty) return images.map((e) => e.url).toList();
  if (imageUrl != null && imageUrl.isNotEmpty) return [imageUrl];
  return const [];
}

/// Element-wise equality of two galleries.
bool galleryImagesEqual(List<GalleryImage> a, List<GalleryImage> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
