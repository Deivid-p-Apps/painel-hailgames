import 'package:flutter_test/flutter_test.dart';
import 'package:painel_hailgames/main.dart';

void main() {
  testWidgets('app abre na tela de conexão', (tester) async {
    await tester.pumpWidget(const PainelHailGamesApp());
    expect(find.text('Painel Hail Games'), findsWidgets);
    expect(find.text('Conectar Supabase'), findsOneWidget);
    expect(find.text('Usar um token de acesso'), findsOneWidget);
  });

  testWidgets('tela de conexão mostra aviso de não-afiliação', (tester) async {
    await tester.pumpWidget(const PainelHailGamesApp());
    expect(find.textContaining('não tem afiliação'), findsOneWidget);
  });
}
