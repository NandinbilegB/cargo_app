/// Өөрийн оюутны кодын сүүлийн цифрээр солино.
const studentDigit = 0;
const tariffPerKg = 2500 + 100 * studentDigit;
const minPrice = 3000;

int priceFor(double kg, {int tariff = tariffPerKg}) {
  final raw = (kg * tariff).round();
  return raw < minPrice ? minPrice : raw;
}

String? validateWeight(double? kg) =>
    kg == null || !(kg > 0 && kg <= 1000) ? '0-ээс их, 1000 кг хүртэл' : null;

String normalizeTrack(String v) => v.trim().toUpperCase();

String? validateTrack(String v) =>
    RegExp(r'^[A-Z0-9]{8,20}$').hasMatch(normalizeTrack(v))
        ? null
        : '8–20 латин үсэг, тоо';

String? validatePhone(String v) =>
    RegExp(r'^[6-9][0-9]{7}$').hasMatch(v) ? null : '6–9-өөр эхэлсэн 8 орон';

String? validatePassword(String v) =>
    v.length >= 6 ? null : 'Дор хаяж 6 тэмдэгт';

enum Role { user, admin }

/// Router-ийн хамгаалалт: чиглүүлэх зам, эсвэл null.
String? redirectFor(Role? role, String path) {
  final isAuth = path == '/login' || path == '/register';
  if (role == null) return isAuth ? null : '/login';
  final home = role == Role.admin ? '/admin' : '/home';
  return path == home || path.startsWith('$home/') ? null : home;
}
