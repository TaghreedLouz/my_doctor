
import 'package:flutter/material.dart';

class _HomeHero extends StatelessWidget {
  const _HomeHero({
    required this.place,
    required this.banners,
    required this.onBookingTap,
  });

  final Map<String, dynamic> place;
  final List<dynamic> banners;
  final VoidCallback onBookingTap;

  static const String _bannerAsset =
      'assets/images/dori_medical_banner.png';

  @override
  Widget build(BuildContext context) {
    final banner = banners.isNotEmpty ? banners.first.raw : null;

    final title = banner is Map
        ? '${banner['title'] ?? place['headline'] ?? 'رعايتك الصحية تبدأ بموعد مناسب'}'
        : '${place['headline'] ?? 'رعايتك الصحية تبدأ بموعد مناسب'}';

    final subtitle = banner is Map
        ? '${banner['subtitle'] ?? banner['description'] ?? place['tagline'] ?? 'تصفحي الخدمات الطبية واحجزي موعدك بسهولة.'}'
        : '${place['tagline'] ?? 'تصفحي الخدمات الطبية واحجزي موعدك بسهولة.'}';

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 250),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF243B3A),
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF238778).withValues(alpha: 0.16),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          // صورة البانر المحلية من assets.
          Positioned.fill(
            child: Image.asset(
              _bannerAsset,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              errorBuilder: (context, error, stackTrace) {
                return const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [
                        Color(0xFF238778),
                        Color(0xFF243B3A),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // طبقة داكنة لقراءة النص بوضوح.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerRight,
                  end: Alignment.centerLeft,
                  colors: [
                    const Color(0xFF243B3A).withValues(alpha: 0.94),
                    const Color(0xFF243B3A).withValues(alpha: 0.78),
                    const Color(0xFF243B3A).withValues(alpha: 0.30),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.38, 0.72, 1.0],
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.17),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.15),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        color: Color(0xFFB7FBED),
                        size: 15,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'رعاية طبية منظمة',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    height: 1.4,
                    fontWeight: FontWeight.w900,
                  ),
                ),

                const SizedBox(height: 9),

                Text(
                  subtitle,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    height: 1.8,
                  ),
                ),

                const SizedBox(height: 18),

                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  child: InkWell(
                    onTap: onBookingTap,
                    borderRadius: BorderRadius.circular(15),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 12,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.calendar_month_rounded,
                            color: Color(0xFF238778),
                            size: 19,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'احجزي موعدًا',
                            style: TextStyle(
                              color: Color(0xFF243B3A),
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          SizedBox(width: 5),
                          Icon(
                            Icons.arrow_back_rounded,
                            color: Color(0xFF238778),
                            size: 17,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
