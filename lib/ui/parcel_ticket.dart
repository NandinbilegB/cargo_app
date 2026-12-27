import 'package:material_ui/material_ui.dart';
import '../domain/status.dart';

const ink = Color(0xFF17324D);
const signal = Color(0xFFE4572E);
const mist = Color(0xFFE9EEF0);

/// Ачааг тээврийн тасалбар шиг харуулна: 5 буудалтай маршрут.
class ParcelTicket extends StatelessWidget {
  const ParcelTicket({super.key, required this.track, required this.title,
      required this.status, this.price});

  final String track;
  final String title;
  final ParcelStatus status;
  final int? price;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(left: BorderSide(color: ink, width: 8)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(track, style: const TextStyle(
            fontSize: 22, fontWeight: FontWeight.w800, color: ink)),
        Text(title),
        const SizedBox(height: 14),
        Row(children: [
          for (final s in ParcelStatus.values) ...[
            if (s.index > 0)
              Expanded(child: Container(height: 3,
                  color: s.index <= status.index ? ink : mist)),
            Icon(s == status ? Icons.local_shipping : Icons.circle,
                size: s == status ? 24 : 10,
                color: s == status ? signal
                    : s.index < status.index ? ink : Colors.black26),
          ],
        ]),
        const SizedBox(height: 10),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(status.label, style: const TextStyle(
              color: signal, fontWeight: FontWeight.w700)),
          Text(price == null ? 'Жинлээгүй' : '$price₮'),
        ]),
      ]),
    );
  }
}
