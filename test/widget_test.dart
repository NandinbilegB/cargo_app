import 'package:cargo_app/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('тасалбар трак код, төлөв харуулна', (tester) async {
    await tester.pumpWidget(const CargoApp());
    expect(find.text('LP00482913CN'), findsOneWidget);
    expect(find.text('Тээвэрлэж байна'), findsOneWidget);
  });
}
