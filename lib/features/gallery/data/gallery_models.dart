import '../../../core/api/app_config.dart';

class GalleryPhoto {
  final String id;
  final String imageUrl;
  final String? caption;
  final String? category;
  final String? classId;
  final String? className;
  final DateTime createdAt;

  const GalleryPhoto({
    required this.id,
    required this.imageUrl,
    required this.caption,
    required this.category,
    required this.classId,
    required this.className,
    required this.createdAt,
  });

  factory GalleryPhoto.fromJson(Map<String, dynamic> json) {
    final schoolClass = json['class'] as Map<String, dynamic>?;
    return GalleryPhoto(
      id: json['id'] as String,
      imageUrl: json['imageUrl'] as String,
      caption: json['caption'] as String?,
      category: json['category'] as String?,
      classId: json['classId'] as String?,
      className: schoolClass?['name'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  String get absoluteImageUrl => '${AppConfig.apiOrigin}$imageUrl';

  String get categoryLabel {
    switch (category) {
      case 'events':
        return 'Events';
      case 'sports':
        return 'Sports';
      case 'academic':
        return 'Academic';
      case 'general':
        return 'General';
      default:
        return 'General';
    }
  }

  /// The filter pill this photo belongs to beyond "All" — its class if
  /// tagged to one (matching the mockup's "Class JSS2A" pill), else its
  /// category.
  String get filterLabel => className != null ? 'Class $className' : categoryLabel;
}

/// An advert-style banner shown at the top of the Gallery, targeted at one
/// or more roles by the Proprietor (managed on web) — `GET /gallery/banners/mine`
/// already filters to only what the current user's role should see.
class GalleryBanner {
  final String id;
  final String imageUrl;
  final String title;
  final String? description;
  final String? buttonLabel;
  final String? linkUrl;
  final String? amount;

  const GalleryBanner({
    required this.id,
    required this.imageUrl,
    required this.title,
    required this.description,
    required this.buttonLabel,
    required this.linkUrl,
    required this.amount,
  });

  factory GalleryBanner.fromJson(Map<String, dynamic> json) {
    return GalleryBanner(
      id: json['id'] as String,
      imageUrl: json['imageUrl'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      buttonLabel: json['buttonLabel'] as String?,
      linkUrl: json['linkUrl'] as String?,
      amount: json['amount'] as String?,
    );
  }

  String get absoluteImageUrl => '${AppConfig.apiOrigin}$imageUrl';
}
