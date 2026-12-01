import '../../../core/models/school.dart';

/// Decorative-only entries for the school picker — clearly fictional names,
/// never resembling a real tenant on this platform. None of these are backed
/// by a real school; selecting one shows an explanatory dialog instead of
/// proceeding (see SchoolSelectScreen). Slugs are namespaced with `demo-` so
/// they can never collide with a real tenant slug.
final List<School> kDummySchools = [
  const School(id: 'demo-1', name: 'Bluebell Academy', slug: 'demo-bluebell', isDemo: true),
  const School(id: 'demo-2', name: 'Northgate International School', slug: 'demo-northgate', isDemo: true),
  const School(id: 'demo-3', name: 'Sunview Grammar School', slug: 'demo-sunview', isDemo: true),
  const School(id: 'demo-4', name: 'Cedar Grove Academy', slug: 'demo-cedargrove', isDemo: true),
  const School(id: 'demo-5', name: 'Maple Leaf International School', slug: 'demo-mapleleaf', isDemo: true),
  const School(id: 'demo-6', name: 'Crestwood High School', slug: 'demo-crestwood', isDemo: true),
  const School(id: 'demo-7', name: 'Silverline Academy', slug: 'demo-silverline', isDemo: true),
  const School(id: 'demo-8', name: 'Harmony International School', slug: 'demo-harmony', isDemo: true),
  const School(id: 'demo-9', name: 'Brightpath Academy', slug: 'demo-brightpath', isDemo: true),
  const School(id: 'demo-10', name: 'Willowbrook School', slug: 'demo-willowbrook', isDemo: true),
];
