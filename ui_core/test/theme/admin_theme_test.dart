import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:antinvestor_ui_core/antinvestor_ui_core.dart';

void main() {
  const light = ColorScheme.light(
    primary: Color(0xFF031632),
    secondary: Color(0xFF0058BE),
    surface: Color(0xFFF9F9FF),
    outline: Color(0xFF75777E),
  );

  group('parseHexColour', () {
    test('accepts #rrggbb', () {
      expect(parseHexColour('#0f8534'), const Color(0xFF0F8534));
      expect(parseHexColour(' #FFFFFF '), const Color(0xFFFFFFFF));
    });

    test('rejects everything else', () {
      for (final raw in [
        '',
        'red',
        '#fff',
        '#12345',
        '#1234567',
        null,
        42,
        '#gggggg',
      ]) {
        expect(parseHexColour(raw), isNull, reason: '$raw');
      }
    });
  });

  group('AdminBranding.fromProperties', () {
    test('reads the shared partition properties', () {
      final b = AdminBranding.fromProperties({
        'branding_name': '  Stawi CV ',
        'branding_logo_url': 'https://cdn.example/logo.svg',
        'branding_icon_url': 'https://cdn.example/icon.png',
        'branding_primary_colour': '#0f8534',
        'branding_background_colour': '#ffffff',
        'branding_accent_colour': '#e8b530',
        'locale': 'en',
      });
      expect(b.name, 'Stawi CV');
      expect(b.logoUrl, 'https://cdn.example/logo.svg');
      expect(b.primary, const Color(0xFF0F8534));
      expect(b.accent, const Color(0xFFE8B530));
      expect(b.locale, 'en');
    });

    test('drops invalid colours and unsafe URLs', () {
      final b = AdminBranding.fromProperties({
        'branding_primary_colour': 'green',
        'branding_logo_url': 'javascript:alert(1)',
        'branding_icon_url': 'http://ok.example/icon.png',
      });
      expect(b.primary, isNull);
      expect(b.logoUrl, '');
      expect(b.iconUrl, 'http://ok.example/icon.png');
    });

    test('bounds the name', () {
      final b = AdminBranding.fromProperties({'branding_name': 'x' * 200});
      expect(b.name.length, AdminBranding.maxNameLength);
    });

    test('merge fills only empty fields', () {
      const fallback = AdminBranding(
        name: 'Fallback',
        primary: Color(0xFF112233),
      );
      final merged = const AdminBranding(name: 'Mine').merge(fallback);
      expect(merged.name, 'Mine');
      expect(merged.primary, const Color(0xFF112233));
    });
  });

  group('AdminTheme.tune', () {
    test('applies the brand and readable foregrounds', () {
      final tuned = AdminTheme.tune(
        light,
        brightness: Brightness.light,
        branding: const AdminBranding(
          primary: Color(0xFF0F8534),
          accent: Color(0xFFE8B530),
          background: Color(0xFFFFFFFF),
        ),
      );
      expect(tuned.primary, const Color(0xFF0F8534));
      expect(tuned.secondary, const Color(0xFFE8B530));
      expect(tuned.surface, const Color(0xFFFFFFFF));
      expect(tuned.onSurface, AdminTheme.readableOn(const Color(0xFFFFFFFF)));
      expect(tuned.onPrimary, AdminTheme.readableOn(const Color(0xFF0F8534)));
    });

    test('without a brand the core roles are unchanged', () {
      final tuned = AdminTheme.tune(light, brightness: Brightness.light);
      expect(tuned.primary, light.primary);
      expect(tuned.secondary, light.secondary);
      expect(tuned.surface, light.surface);
      expect(tuned.brightness, Brightness.light);
    });

    test('dark brightness keeps a dark scheme', () {
      const dark = ColorScheme.dark(
        primary: Color(0xFF0F8534),
        surface: Color(0xFF0A1F14),
      );
      final tuned = AdminTheme.tune(
        dark,
        brightness: Brightness.dark,
        branding: const AdminBranding(primary: Color(0xFF0F8534)),
      );
      expect(tuned.brightness, Brightness.dark);
      expect(tuned.onSurface, AdminTheme.readableOn(const Color(0xFF0A1F14)));
    });

    test('readableOn picks dark ink on light and white on dark', () {
      expect(
        AdminTheme.readableOn(const Color(0xFFFFFFFF)),
        const Color(0xFF08111A),
      );
      expect(AdminTheme.readableOn(const Color(0xFF000000)), Colors.white);
    });
  });
}
