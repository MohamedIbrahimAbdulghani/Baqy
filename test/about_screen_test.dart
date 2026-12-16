import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:baqy/core/constants/app_links.dart';
import 'package:baqy/features/settings/presentation/screens/about_screen.dart';
import 'package:baqy/l10n/app_localizations.dart';

Widget _buildAboutTestApp({
  required Locale locale,
  AboutUrlLauncher? urlLauncher,
}) {
  return ProviderScope(
    child: MaterialApp(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: AboutScreen(urlLauncher: urlLauncher),
    ),
  );
}

void main() {
  testWidgets('AboutScreen renders credit, email, and links in Arabic at 360dp without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final calls = <({Uri uri, LaunchMode mode})>[];

    await tester.pumpWidget(
      _buildAboutTestApp(
        locale: const Locale('ar'),
        urlLauncher: (uri, {mode = LaunchMode.platformDefault}) async {
          calls.add((uri: uri, mode: mode));
          return true;
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('عن التطبيق'), findsOneWidget);
    expect(find.text('باقي'), findsOneWidget);
    expect(find.text('تطوير: محمد إبراهيم عبد الغني'), findsOneWidget);
    expect(find.text(AppLinks.supportEmail), findsOneWidget);
    expect(find.text('سياسة الخصوصية'), findsOneWidget);
    expect(find.text('حذف الحساب والبيانات'), findsOneWidget);

    await tester.tap(find.text(AppLinks.supportEmail));
    await tester.pump();
    await tester.tap(find.text('سياسة الخصوصية'));
    await tester.pump();
    await tester.tap(find.text('حذف الحساب والبيانات'));
    await tester.pump();

    expect(calls, hasLength(3));
    expect(calls[0].uri, Uri(scheme: 'mailto', path: AppLinks.supportEmail));
    expect(calls[1].uri, Uri.parse(AppLinks.privacyPolicyUrl));
    expect(calls[1].mode, LaunchMode.externalApplication);
    expect(calls[2].uri, Uri.parse(AppLinks.deleteAccountUrl));
    expect(calls[2].mode, LaunchMode.externalApplication);
  });

  testWidgets('AboutScreen renders credit, email, and links in English at 360dp without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _buildAboutTestApp(
        locale: const Locale('en'),
        urlLauncher: (uri, {mode = LaunchMode.platformDefault}) async => true,
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('About the app'), findsOneWidget);
    expect(find.text('Baqy'), findsOneWidget);
    expect(
      find.text('Developed by Mohamed Ibrahim Abdulghani'),
      findsOneWidget,
    );
    expect(find.text(AppLinks.supportEmail), findsOneWidget);
    expect(find.text('Privacy Policy'), findsOneWidget);
    expect(find.text('Delete account and data'), findsOneWidget);
  });

  testWidgets('AboutScreen shows Arabic snackbar and does not crash when launcher fails',
      (tester) async {
    await tester.pumpWidget(
      _buildAboutTestApp(
        locale: const Locale('ar'),
        urlLauncher: (uri, {mode = LaunchMode.platformDefault}) async => false,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('سياسة الخصوصية'));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('تعذر فتح الرابط'), findsOneWidget);
  });
}
