import 'package:doorka/app_design.dart';
import 'package:doorka/app_models.dart';
import 'package:doorka/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

ThemeData theme(Brightness brightness) =>
    buildAppTheme(brightness: brightness, textTheme: ThemeData().textTheme);

double contrast(Color a, Color b) {
  final first = a.computeLuminance();
  final second = b.computeLuminance();
  return first > second
      ? (first + .05) / (second + .05)
      : (second + .05) / (first + .05);
}

void main() {
  test('standard icon sizes are 24 in both themes', () {
    for (final brightness in Brightness.values) {
      final actual = theme(brightness);
      expect(actual.iconTheme.size, 24);
      expect(actual.primaryIconTheme.size, 24);
      expect(actual.iconButtonTheme.style!.iconSize!.resolve({}), 24);
      expect(actual.appBarTheme.iconTheme!.size, 24);
      expect(actual.appBarTheme.actionsIconTheme!.size, 24);
    }
  });
  testWidgets('uses system typography on iOS and Android', (tester) async {
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
      debugDefaultTargetPlatformOverride = platform;
      for (final brightness in Brightness.values) {
        final expected = ThemeData(brightness: brightness).textTheme;
        final actual = buildAppTheme(brightness: brightness).textTheme;
        expect(actual.bodyMedium!.fontFamily, expected.bodyMedium!.fontFamily);
        expect(actual.titleLarge!.fontFamily, expected.titleLarge!.fontFamily);
        expect(actual.bodyMedium!.fontSize, 13);
        expect(actual.bodyMedium!.fontWeight, FontWeight.w400);
        expect(actual.titleLarge!.fontWeight, FontWeight.w700);
      }
    }
    debugDefaultTargetPlatformOverride = null;
  });
  test('shared palettes keep body text readable on all standard surfaces', () {
    for (final colors in [AppColors.light, AppColors.dark]) {
      for (final surface in [
        colors.background,
        colors.surface,
        colors.surfaceSoft,
      ]) {
        for (final foreground in [colors.textPrimary, colors.textSecondary]) {
          expect(contrast(foreground, surface), greaterThanOrEqualTo(4.5));
        }
      }
      expect(
        contrast(colors.onAccent, colors.brandFill),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        theme(colors.brightness).scaffoldBackgroundColor,
        colors.background,
      );
      expect(
        theme(colors.brightness).extension<AppColors>()!.surface,
        colors.surface,
      );
    }
  });

  test('shared palettes interpolate all semantic surfaces', () {
    expect(
      AppColors.light.lerp(AppColors.dark, .5).surface,
      Color.lerp(AppColors.light.surface, AppColors.dark.surface, .5),
    );
  });

  testWidgets(
    'changing themes retains the active route and unsaved form text',
    (tester) async {
      final mode = ValueNotifier(ThemeMode.light);
      addTearDown(mode.dispose);
      await tester.pumpWidget(
        ValueListenableBuilder<ThemeMode>(
          valueListenable: mode,
          builder: (_, value, _) => MaterialApp(
            theme: theme(Brightness.light),
            darkTheme: theme(Brightness.dark),
            themeMode: value,
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const _ThemeForm()),
                  ),
                  child: const Text('Open form'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open form'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Niezapisana notatka');
      final state = tester.state(find.byType(_ThemeForm));
      mode.value = ThemeMode.dark;
      await tester.pumpAndSettle();
      expect(tester.state(find.byType(_ThemeForm)), same(state));
      expect(find.text('Niezapisana notatka'), findsOneWidget);
      final context = tester.element(find.byType(TextField));
      expect(Theme.of(context).brightness, Brightness.dark);
      expect(context.appColors.background, AppColors.dark.background);
      mode.value = ThemeMode.light;
      await tester.pumpAndSettle();
      expect(Theme.of(context).brightness, Brightness.light);
      expect(find.text('Niezapisana notatka'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('system mode responds to platform brightness', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme(Brightness.light),
        darkTheme: theme(Brightness.dark),
        themeMode: ThemeMode.system,
        home: const _ThemeForm(),
      ),
    );
    expect(
      Theme.of(tester.element(find.byType(TextField))).brightness,
      Brightness.light,
    );
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(TextField))).brightness,
      Brightness.dark,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final brightness in Brightness.values) {
    testWidgets('contact content fits narrow screens in $brightness', (
      tester,
    ) async {
      final contact = Contact.fromMap({
        'id': 'theme-contact',
        'contact_name': 'Anna Kowalska',
        'phone': '123456789',
        'address': 'Olszanica 122/5, 59-517',
        'note': 'Notatka klienta widoczna w obu motywach.',
      });
      for (final width in [320.0, 390.0]) {
        await tester.binding.setSurfaceSize(Size(width, 850));
        await tester.pumpWidget(
          MaterialApp(
            theme: theme(brightness),
            home: Scaffold(
              body: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: ContactInformationCard(contact: contact),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Anna Kowalska'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      await tester.binding.setSurfaceSize(null);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}

class _ThemeForm extends StatefulWidget {
  const _ThemeForm();

  @override
  State<_ThemeForm> createState() => _ThemeFormState();
}

class _ThemeFormState extends State<_ThemeForm> {
  final controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.appColors.background,
    body: TextField(controller: controller),
  );
}
