import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/api/app_config.dart';
import '../../core/models/school.dart';

/// The small school-icon badge shown in every persona's top bar — shows the
/// Proprietor-uploaded logo when one exists, falling back to a generic
/// school icon on the brand color otherwise. [borderRadius] null renders a
/// circle (Student/Parent's Figma), a value renders a rounded square
/// (Teacher's Figma).
class SchoolBadge extends StatelessWidget {
  final School? school;
  final double size;
  final double? borderRadius;

  /// Shown when there's no logo, or the image fails to load. Defaults to a
  /// generic school icon on the brand color — pass something more
  /// distinctive (e.g. InitialsAvatar) for contexts showing many schools
  /// side by side, where every logo-less entry looking identical hurts.
  final Widget? fallback;

  const SchoolBadge({super.key, required this.school, this.size = 36, this.borderRadius, this.fallback});

  @override
  Widget build(BuildContext context) {
    final logoUrl = school?.logoUrl;
    final brand = Theme.of(context).colorScheme.primary;

    Widget renderFallback() {
      if (fallback != null) return fallback!;
      final shapeDecoration = borderRadius != null
          ? BoxDecoration(color: brand, borderRadius: BorderRadius.circular(borderRadius!))
          : BoxDecoration(color: brand, shape: BoxShape.circle);
      return Container(
        width: size,
        height: size,
        decoration: shapeDecoration,
        child: Icon(Icons.school, color: Colors.white, size: size * 0.5),
      );
    }

    if (logoUrl == null || logoUrl.isEmpty) {
      return renderFallback();
    }

    // Super Admin-set logos are stored as full URLs; Proprietor uploads (the
    // new self-service path) return a relative /uploads/... path instead.
    final resolvedUrl = logoUrl.startsWith('http') ? logoUrl : '${AppConfig.apiOrigin}$logoUrl';
    final clip = borderRadius != null ? BorderRadius.circular(borderRadius!) : BorderRadius.circular(size / 2);

    // The branding uploader (web) accepts SVG, but Flutter's built-in
    // Image widget only decodes raster formats — it silently fails (falls
    // to the error builder) on an .svg URL. Route those through flutter_svg
    // instead of just hoping every uploaded logo happens to be a raster.
    final isSvg = resolvedUrl.toLowerCase().endsWith('.svg');

    return ClipRRect(
      borderRadius: clip,
      child: isSvg
          ? _NetworkSvg(url: resolvedUrl, size: size, fallback: renderFallback())
          : Image.network(
              resolvedUrl,
              width: size,
              height: size,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return renderFallback();
              },
              errorBuilder: (context, error, stackTrace) => renderFallback(),
            ),
    );
  }
}

/// flutter_svg's own network loader doesn't expose a simple per-widget error
/// callback the way Image.network does, so bytes are fetched directly (Dio,
/// already a dependency) and handled with an ordinary FutureBuilder — same
/// loading/error-falls-back-to-[fallback] behavior as the raster path above.
class _NetworkSvg extends StatefulWidget {
  final String url;
  final double size;
  final Widget fallback;

  const _NetworkSvg({required this.url, required this.size, required this.fallback});

  @override
  State<_NetworkSvg> createState() => _NetworkSvgState();
}

class _NetworkSvgState extends State<_NetworkSvg> {
  late Future<Uint8List> _bytes;

  @override
  void initState() {
    super.initState();
    _bytes = _fetch();
  }

  @override
  void didUpdateWidget(covariant _NetworkSvg oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _bytes = _fetch();
    }
  }

  Future<Uint8List> _fetch() async {
    final response = await Dio().get<List<int>>(
      widget.url,
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(response.data!);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: _bytes,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done || !snapshot.hasData) {
          return widget.fallback;
        }
        if (snapshot.hasError) {
          return widget.fallback;
        }
        return SvgPicture.memory(
          snapshot.data!,
          width: widget.size,
          height: widget.size,
          fit: BoxFit.cover,
          placeholderBuilder: (context) => widget.fallback,
        );
      },
    );
  }
}
