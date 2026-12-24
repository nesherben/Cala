import 'package:cala/ui/launch_curtain.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final curtain = find.byKey(const ValueKey('portada'));

  Future<void> start(WidgetTester tester, {bool still = false}) =>
      tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: still),
          child: const LaunchCurtain(child: SizedBox()),
        ),
      );

  Future<void> wait(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 50) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('la portada espera a la escena y luego se retira', (t) async {
    await start(t);
    await wait(t, 1500);
    expect(curtain, findsOneWidget);
    LaunchCurtain.open();
    await wait(t, 300);
    expect(curtain, findsOneWidget);
    await wait(t, 700);
    expect(curtain, findsNothing);
  });

  testWidgets('con la escena lista, deja irse antes a la de Android', (
    t,
  ) async {
    await start(t);
    LaunchCurtain.open();
    await wait(t, 450);
    expect(curtain, findsOneWidget);
    await wait(t, 1000);
    expect(curtain, findsNothing);
  });

  testWidgets('sin escena, se abre igual', (t) async {
    await start(t);
    await wait(t, 6000);
    expect(curtain, findsNothing);
  });

  testWidgets('sin animaciones, se quita de una vez', (t) async {
    await start(t, still: true);
    LaunchCurtain.open();
    await wait(t, 1000);
    expect(curtain, findsNothing);
  });
}
