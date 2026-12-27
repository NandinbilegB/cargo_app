import 'package:cargo_app/domain/status.dart';
import 'package:cargo_app/ui/parcel_ticket.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('тасалбар трак код, төлөв харуулна', (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: ParcelTicket(track: 'AB12CD34', title: 'Гутал',
                status: ParcelStatus.shipping))));
    expect(find.text('AB12CD34'), findsOneWidget);
    expect(find.text('Тээвэрлэж байна'), findsOneWidget);
  });
}
