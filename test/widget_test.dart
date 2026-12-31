import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:rafeeq_al_quran/main.dart';
import 'package:rafeeq_al_quran/providers/app_state.dart';
import 'package:rafeeq_al_quran/screens/auth/setup_admin_screen.dart';

void main() {
  testWidgets('App renders SetupAdminScreen in Arabic RTL on first run', (tester) async {
    final state = AppState()
      ..isInitializing = false
      ..hasAdmin = false;

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const RafeeqAlQuranApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SetupAdminScreen), findsOneWidget);
    expect(find.text('رفيق القرآن'), findsOneWidget);
    expect(find.text('الإعداد الأول: إنشاء حساب المدير الرئيسي'), findsOneWidget);
    final dir = Directionality.of(tester.element(find.byType(SetupAdminScreen)));
    expect(dir, TextDirection.rtl);
  });
}
