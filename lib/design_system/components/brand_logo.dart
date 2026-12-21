import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Another company's own logo, bundled with the app so it shows offline.
/// Never tinted. Logos are drawn for light backgrounds, so the tile stays
/// light in dark mode.
class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    required this.asset,
    this.size = 44,
    this.fallback = LucideIcons.globe,
  });

  final String asset;
  final double size;

  /// Shown while the logo loads, or when there is none.
  final IconData fallback;

  /// The Supabase logo, for the backup screens.
  static const supabase = 'assets/connector_logos/supabase.svg';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final icon = Icon(
      fallback,
      size: size * 0.5,
      color: colors.onSurfaceVariant,
    );
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.18),
      decoration: BoxDecoration(
        color: isDark
            ? colors.onSurface.withValues(alpha: 0.92)
            : colors.surfaceBright,
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: isDark ? 0.2 : 0.45),
        ),
      ),
      child: ExcludeSemantics(
        child: asset.endsWith('.svg')
            ? SvgPicture.asset(
                asset,
                fit: BoxFit.contain,
                placeholderBuilder: (_) => icon,
              )
            : Image.asset(
                asset,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, __, ___) => icon,
              ),
      ),
    );
  }
}
