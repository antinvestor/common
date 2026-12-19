import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_theme.dart';

/// The partition's brand, as the admin renders it.
///
/// Values come from the same tenancy partition properties the sign-in page and
/// the hosted checkout read, so a partition is branded once for every hosted
/// surface. Invalid values are dropped rather than rendered.
class AdminBranding {
  const AdminBranding({
    this.name = '',
    this.logoUrl = '',
    this.iconUrl = '',
    this.primary,
    this.background,
    this.accent,
    this.locale = '',
  });

  final String name;
  final String logoUrl;
  final String iconUrl;
  final Color? primary;
  final Color? background;
  final Color? accent;
  final String locale;

  static const maxNameLength = 60;
  static const maxUrlLength = 500;

  /// Reads `branding_*` and `locale` from a partition's properties.
  static AdminBranding fromProperties(Map<String, dynamic> properties) {
    String text(String key, int max) {
      final raw = (properties[key] ?? '').toString().trim();
      return raw.length > max ? raw.substring(0, max) : raw;
    }

    return AdminBranding(
      name: text('branding_name', maxNameLength),
      logoUrl: safeBrandingUrl(properties['branding_logo_url']),
      iconUrl: safeBrandingUrl(properties['branding_icon_url']),
      primary: parseHexColour(properties['branding_primary_colour']),
      background: parseHexColour(properties['branding_background_colour']),
      accent: parseHexColour(properties['branding_accent_colour']),
      locale: text('locale', 12),
    );
  }

  /// This brand with [fallback] filling every empty field.
  AdminBranding merge(AdminBranding fallback) {
    return AdminBranding(
      name: name.isEmpty ? fallback.name : name,
      logoUrl: logoUrl.isEmpty ? fallback.logoUrl : logoUrl,
      iconUrl: iconUrl.isEmpty ? fallback.iconUrl : iconUrl,
      primary: primary ?? fallback.primary,
      background: background ?? fallback.background,
      accent: accent ?? fallback.accent,
      locale: locale.isEmpty ? fallback.locale : locale,
    );
  }
}

/// `#rrggbb` to a colour; null when absent or invalid.
Color? parseHexColour(Object? raw) {
  final value = (raw ?? '').toString().trim();
  final match = RegExp(r'^#([0-9a-fA-F]{6})$').firstMatch(value);
  if (match == null) return null;
  return Color(int.parse('FF${match.group(1)}', radix: 16));
}

/// An absolute http(s) branding URL within the length bound; '' otherwise.
String safeBrandingUrl(Object? raw) {
  final value = (raw ?? '').toString().trim();
  if (value.isEmpty || value.length > AdminBranding.maxUrlLength) return '';
  final uri = Uri.tryParse(value);
  if (uri == null || uri.host.isEmpty) return '';
  if (uri.scheme != 'http' && uri.scheme != 'https') return '';
  return value;
}

/// Builds the admin theme from the platform theme plus a partition's brand.
class AdminTheme {
  const AdminTheme._();

  /// The full platform theme with [branding] applied.
  static ThemeData build({
    required Brightness brightness,
    AdminBranding branding = const AdminBranding(),
  }) {
    final base = brightness == Brightness.dark
        ? AppTheme.darkTheme
        : AppTheme.lightTheme;
    final tuned = tune(
      base.colorScheme,
      brightness: brightness,
      branding: branding,
    );
    return base.copyWith(
      colorScheme: tuned,
      scaffoldBackgroundColor: tuned.surface,
      cardTheme: base.cardTheme.copyWith(color: tuned.surfaceContainerLowest),
    );
  }

  /// [scheme] with [branding] applied, every role kept readable.
  ///
  /// Pure (no font or platform dependency), so themes can be tested and
  /// composed without building a whole app.
  static ColorScheme tune(
    ColorScheme scheme, {
    required Brightness brightness,
    AdminBranding branding = const AdminBranding(),
  }) {
    final primary = branding.primary ?? scheme.primary;
    final accent = branding.accent ?? scheme.secondary;
    final surface = branding.background ?? scheme.surface;
    final primaryContainer = Color.lerp(primary, surface, 0.85)!;
    final secondaryContainer = Color.lerp(accent, surface, 0.85)!;
    final towardsWhite = brightness == Brightness.light;

    return scheme.copyWith(
      brightness: brightness,
      primary: primary,
      onPrimary: readableOn(primary),
      primaryContainer: primaryContainer,
      onPrimaryContainer: readableOn(primaryContainer),
      secondary: accent,
      onSecondary: readableOn(accent),
      secondaryContainer: secondaryContainer,
      onSecondaryContainer: readableOn(secondaryContainer),
      surface: surface,
      onSurface: readableOn(surface),
      surfaceContainerLowest: Color.lerp(
        surface,
        Colors.white,
        towardsWhite ? 0.6 : 0.05,
      )!,
      surfaceContainerLow: Color.lerp(
        surface,
        primary,
        towardsWhite ? 0.04 : 0.08,
      )!,
      surfaceContainer: Color.lerp(
        surface,
        primary,
        towardsWhite ? 0.07 : 0.12,
      )!,
      surfaceContainerHigh: Color.lerp(
        surface,
        primary,
        towardsWhite ? 0.1 : 0.16,
      )!,
      surfaceContainerHighest: Color.lerp(
        surface,
        primary,
        towardsWhite ? 0.13 : 0.2,
      )!,
      outlineVariant: Color.lerp(surface, scheme.outline, 0.35)!,
    );
  }

  /// Black or white, whichever reads on [background].
  static Color readableOn(Color background) {
    return background.computeLuminance() > 0.45
        ? const Color(0xFF08111A)
        : Colors.white;
  }
}

/// The partition brand used by the admin. The host overrides this once it has
/// read the partition properties.
final adminBrandingProvider = Provider<AdminBranding>(
  (ref) => const AdminBranding(),
);

/// Light/dark/system preference.
final adminThemeModeProvider = Provider<ThemeMode>((ref) => ThemeMode.system);

/// Both themes for the current brand, ready for MaterialApp.
final adminThemesProvider = Provider<({ThemeData light, ThemeData dark})>((
  ref,
) {
  final branding = ref.watch(adminBrandingProvider);
  return (
    light: AdminTheme.build(brightness: Brightness.light, branding: branding),
    dark: AdminTheme.build(brightness: Brightness.dark, branding: branding),
  );
});
