import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/api/api_exception.dart';
import '../../../shared/widgets/app_header_bar.dart';
import '../data/gallery_models.dart';
import '../data/gallery_repository.dart';

class GalleryScreen extends ConsumerStatefulWidget {
  /// Only set when this screen is reached as a persona's own bottom-nav tab
  /// (currently Parent) rather than pushed as a sub-page from Profile.
  final Widget? bottomNavigationBar;

  const GalleryScreen({super.key, this.bottomNavigationBar});

  @override
  ConsumerState<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends ConsumerState<GalleryScreen> {
  String _selectedFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final photos = ref.watch(galleryPhotosProvider);
    final banners = ref.watch(galleryBannersProvider);

    return Scaffold(
      appBar: const AppHeaderBar(title: 'Gallery'),
      bottomNavigationBar: widget.bottomNavigationBar,
      body: photos.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) {
          final isForbidden = error is ApiException && error.statusCode == 403;
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isForbidden
                        ? "You don't have permission to view the gallery."
                        : 'Could not load the gallery.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: kGreyColor),
                  ),
                  if (!isForbidden) ...[
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () => ref.invalidate(galleryPhotosProvider),
                      child: const Text('Retry'),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
        data: (list) {
          final filters = ['All', ...list.map((p) => p.filterLabel).toSet()];
          final visible = _selectedFilter == 'All'
              ? list
              : list.where((p) => p.filterLabel == _selectedFilter).toList();

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: banners.maybeWhen(
                  data: (list) => list.isEmpty
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: SizedBox(
                            height: 220,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              itemCount: list.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 12),
                              itemBuilder: (context, index) => _GalleryBannerCard(banner: list[index]),
                            ),
                          ),
                        ),
                  orElse: () => const SizedBox.shrink(),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: filters.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final label = filters[index];
                      final selected = label == _selectedFilter;
                      return ChoiceChip(
                        label: Text(label),
                        selected: selected,
                        onSelected: (_) => setState(() => _selectedFilter = label),
                        selectedColor: Theme.of(context).colorScheme.primary,
                        labelStyle: TextStyle(color: selected ? Colors.white : Colors.black87, fontWeight: FontWeight.w600),
                        backgroundColor: Colors.white,
                        shape: StadiumBorder(side: BorderSide(color: selected ? Theme.of(context).colorScheme.primary : const Color(0xFFE2E8F0))),
                      );
                    },
                  ),
                ),
              ),
              if (visible.isEmpty)
                const SliverFillRemaining(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Text('No photos in this category yet.', style: TextStyle(color: kGreyColor)),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final photo = visible[index];
                        return _PhotoThumbnail(
                          photo: photo,
                          onTap: () => context.push(Routes.photoLightbox, extra: {'photo': photo}),
                        );
                      },
                      childCount: visible.length,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _GalleryBannerCard extends StatelessWidget {
  final GalleryBanner banner;

  const _GalleryBannerCard({required this.banner});

  @override
  Widget build(BuildContext context) {
    final hasLink = banner.linkUrl != null && banner.linkUrl!.isNotEmpty;
    return InkWell(
      onTap: hasLink
          ? () => launchUrl(Uri.parse(banner.linkUrl!), mode: LaunchMode.externalApplication)
          : null,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 190,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Image.network(
                  banner.absoluteImageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(color: const Color(0xFFF1F5F9)),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    banner.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  if (banner.amount != null && banner.amount!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      '₦${double.tryParse(banner.amount!)?.toStringAsFixed(0) ?? banner.amount}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  // Always reserves 2 lines of space, whether or not this
                  // banner actually has a description — otherwise a banner
                  // with no description, or a shorter one, renders visibly
                  // shorter than its neighbors in the row.
                  SizedBox(
                    height: 32,
                    child: Text(
                      banner.description ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: kGreyColor, fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Same reasoning — always reserves the link row's height.
                  SizedBox(
                    height: 16,
                    child: hasLink
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                banner.buttonLabel?.isNotEmpty == true ? banner.buttonLabel! : 'Learn more',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(Icons.arrow_forward, size: 12, color: Theme.of(context).colorScheme.primary),
                            ],
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoThumbnail extends StatelessWidget {
  final GalleryPhoto photo;
  final VoidCallback onTap;

  const _PhotoThumbnail({required this.photo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.network(
          photo.absoluteImageUrl,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return Container(color: const Color(0xFFF1F5F9));
          },
          errorBuilder: (context, error, stackTrace) {
            return Container(
              color: const Color(0xFFF1F5F9),
              child: const Icon(Icons.broken_image_outlined, color: kGreyColor),
            );
          },
        ),
      ),
    );
  }
}
