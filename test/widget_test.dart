import 'package:flutter_test/flutter_test.dart';
import 'package:painel_hailgames/app.dart';
import 'package:painel_hailgames/data/auth/session.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

void main() {
  late SessionController session;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    session = SessionController(secure: FakeSecureStorage());
  });

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(PainelHailGamesApp(
      sessionOverride: session,
      prefsOverride: prefs,
      bindDeepLinks: false,
    ));
    await tester.pumpAndSettle();
  }

  Future<void> pumpAppPastOnboarding(WidgetTester tester) async {
    await prefs.setBool('onboarding_done', true);
    await pumpApp(tester);
  }

  testWidgets('onboarding aparece antes da tela de conexão', (tester) async {
    await pumpApp(tester);
    expect(find.text('Seu blog, no seu bolso'), findsOneWidget);
    expect(find.text('Avançar'), findsOneWidget);
    expect(find.text('Conectar Supabase'), findsNothing);
  });

  testWidgets('avançar no onboarding muda de página', (tester) async {
    await pumpApp(tester);
    expect(find.text('Publicar em segundos'), findsNothing);
    await tester.tap(find.text('Avançar'));
    await tester.pumpAndSettle();
    expect(find.text('Publicar em segundos'), findsOneWidget);
    expect(find.text('Seu blog, no seu bolso'), findsNothing);
  });

  testWidgets('última página do onboarding abre a tela de conexão',
      (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Avançar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Avançar'));
    await tester.pumpAndSettle();
    expect(find.text('Começar'), findsOneWidget);
    await tester.tap(find.text('Começar'));
    await tester.pumpAndSettle();
    expect(find.text('Conectar Supabase'), findsOneWidget);
    expect(find.text('Usar um token de acesso'), findsOneWidget);
    expect(find.textContaining('não tem afiliação'), findsOneWidget);
  });

  testWidgets('tela de conexão abre direto quando onboarding já foi visto',
      (tester) async {
    await pumpAppPastOnboarding(tester);
    expect(find.text('Conectar Supabase'), findsOneWidget);
    expect(find.text('Usar um token de acesso'), findsOneWidget);
    expect(find.textContaining('não tem afiliação'), findsOneWidget);
  });

  testWidgets('token sheet valida campo vazio', (tester) async {
    await pumpAppPastOnboarding(tester);
    await tester.tap(find.text('Usar um token de acesso'));
    await tester.pumpAndSettle();
    expect(find.text('Validar e conectar'), findsOneWidget);
    await tester.tap(find.text('Validar e conectar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Cole o token'), findsOneWidget);
  });
}
