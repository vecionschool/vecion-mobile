import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import 'gallery_models.dart';

class GalleryRepository {
  final ApiClient _client;
  GalleryRepository(this._client);

  Future<List<GalleryPhoto>> getPhotos() async {
    final json = await _client.get<List<dynamic>>('/gallery');
    return json.map((e) => GalleryPhoto.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<GalleryBanner>> getBanners() async {
    final json = await _client.get<List<dynamic>>('/gallery/banners/mine');
    return json.map((e) => GalleryBanner.fromJson(e as Map<String, dynamic>)).toList();
  }
}

/// `/uploads/*` is served statically with no auth (same as Assignment and
/// Announcement attachments), so photo bytes are fetched with a plain,
/// unauthenticated request rather than through [ApiClient].
Future<List<int>> downloadPhotoBytes(String absoluteImageUrl) async {
  final response = await Dio().get<List<int>>(
    absoluteImageUrl,
    options: Options(responseType: ResponseType.bytes),
  );
  return response.data!;
}

final galleryRepositoryProvider = Provider<GalleryRepository>((ref) {
  return GalleryRepository(ref.watch(apiClientProvider));
});

final galleryPhotosProvider = FutureProvider.autoDispose<List<GalleryPhoto>>((ref) {
  return ref.watch(galleryRepositoryProvider).getPhotos();
});

final galleryBannersProvider = FutureProvider.autoDispose<List<GalleryBanner>>((ref) {
  return ref.watch(galleryRepositoryProvider).getBanners();
});
