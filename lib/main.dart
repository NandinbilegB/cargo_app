import 'package:flutter/material.dart';
import 'domain/status.dart';
import 'ui/parcel_ticket.dart';

void main() => runApp(const CargoApp());

/// 1-р өдөр: загварын урьдчилсан дэлгэц (жишээ өгөгдөлтэй).
class CargoApp extends StatelessWidget {
  const CargoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: ink, scaffoldBackgroundColor: mist),
      home: Scaffold(
        appBar: AppBar(title: const Text('Миний ачаа'), backgroundColor: mist),
        body: ListView(padding: const EdgeInsets.all(16), children: const [
          ParcelTicket(track: 'LP00482913CN', title: 'Гутал',
              status: ParcelStatus.shipping, price: 6250),
          ParcelTicket(track: 'YT75120044', title: 'Чихэвч',
              status: ParcelStatus.registered),
        ]),
      ),
    );
  }
}
