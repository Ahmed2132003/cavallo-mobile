## IM4 - Mobile data layer: imageUrls for products and posts - STATUS: APPLIED (2026-12-04)
SUMMARY: Product, Post and PublicPost now read `images` and expose `imageUrls`, with a fallback to the single image. New gallery repository contracts send repeated `images` and `remove_image_ids` multipart parts. Legacy fields and existing method signatures are unchanged.
FILES:
NEW lib/core/widgets/gallery_image.dart
NEW test/features/products/data/product_images_test.dart
NEW test/features/content/data/post_images_test.dart
EDIT lib/features/products/domain/product_entity.dart
EDIT lib/features/products/domain/product_repository.dart
EDIT lib/features/products/data/dtos/product_response_dto.dart
EDIT lib/features/products/data/product_repository_impl.dart
EDIT lib/features/content/domain/post_entity.dart
EDIT lib/features/content/domain/public_post_entity.dart
EDIT lib/features/content/domain/post_repository.dart
EDIT lib/features/content/data/dtos/post_response_dto.dart
EDIT lib/features/content/data/dtos/post_public_response_dto.dart
EDIT lib/features/content/data/post_repository_impl.dart
INTERFACES:
GalleryImage({required int id, required String url, int position = 0}); GalleryImage.fromJson(Map<String, dynamic> json)
List<GalleryImage> parseGalleryImages(Object? raw)
List<String> galleryImageUrls(List<GalleryImage> images, String? imageUrl)
bool galleryImagesEqual(List<GalleryImage> a, List<GalleryImage> b)
Product / Post / PublicPost: final List<GalleryImage> images; List<String> get imageUrls; copyWith(images:)
ProductGalleryRepository.createProductWithImages({required int categoryId, required String name, required String description, required String price, required Currency currency, List<File> imageFiles = const [], bool isActive = true}) -> Future<Product>
ProductGalleryRepository.updateProductWithImages({required int productId, int? categoryId, String? name, String? description, String? price, Currency? currency, bool? isActive, List<File> imageFiles = const [], List<int> removeImageIds = const []}) -> Future<Product>
PostGalleryRepository.createPostWithImages({required String caption, List<File> imageFiles = const []}) -> Future<Post>
PostGalleryRepository.updatePost({required int postId, String? caption, List<File> imageFiles = const [], List<int> removeImageIds = const []}) -> Future<Post>
productGalleryRepositoryProvider: Provider<ProductGalleryRepository>
postGalleryRepositoryProvider: Provider<PostGalleryRepository>
DECISIONS:
URL fallback and list equality are shared helpers in gallery_image.dart.
Each repository impl has one private _galleryBody helper that returns either the plain Map or FormData. The old _toFormData, createProduct, updateProduct and createPost are untouched.
The client does not enforce the 10-image limit; the backend does.
DEVIATIONS:
The brief says 8 edits and about 13 files in total. The listed scope needs 10 edits and 3 new files, 13 in total. The 8-file guideline is waived by Ahmed. The change is likely above the 300-380 line estimate and the 400-line budget, mostly because of the repository methods and tests. It was not split, as the brief instructs.
parseGalleryImages also skips entries without an int id.
TESTS: New unit tests written for old and new JSON and for multipart requests. QUICK, flutter analyze and flutter test: NOT RUN.
CARRY-OVER: Screens and presentation wiring (IM5 to IM7).
RISKS:
Repeated-key encoding for a dio list of MultipartFile and of strings is assumed from dio 5 behaviour; the new tests are meant to verify it.
moderation_status.dart was not in the context. The post tests assume 'published' is a valid wire status.
Widget tests and unit tests were not run.
Files are CRLF on disk; the applier is expected to match EOL-insensitively.
copyWith cannot reset imageUrl to null (existing behaviour). When changing a gallery through copyWith, an empty images list still falls back to the old imageUrl.
