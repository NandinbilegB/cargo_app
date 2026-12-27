import 'package:cargo_app/domain/rules.dart';
import 'package:cargo_app/domain/status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('үнэ: жин × тариф', () => expect(priceFor(2.5, tariff: 2500), 6250));
  test('үнэ: бүхэлчлэх', () => expect(priceFor(1.234, tariff: 2500), 3085));
  test('үнэ: доод үнэ', () => expect(priceFor(0.5, tariff: 2500), 3000));
  test('жингийн хязгаар', () {
    expect(validateWeight(0), isNotNull);
    expect(validateWeight(1000), isNull);
    expect(validateWeight(1000.1), isNotNull);
  });
  test('трак код', () {
    expect(validateTrack('ab12cd34'), isNull);
    expect(validateTrack('ab-12'), isNotNull);
  });
  test('утас, нууц үг', () {
    expect(validatePhone('99112233'), isNull);
    expect(validatePhone('19112233'), isNotNull);
    expect(validatePassword('12345'), isNotNull);
  });
  test('төлөв алгасахгүй, буцахгүй', () {
    expect(checkAdvance(ParcelStatus.registered, ParcelStatus.shipping, 1),
        isNotNull);
    expect(checkAdvance(ParcelStatus.arrived, ParcelStatus.shipping, 1),
        isNotNull);
  });
  test('жингүй бол тээвэрлэхгүй', () {
    expect(checkAdvance(ParcelStatus.warehoused, ParcelStatus.shipping, null),
        isNotNull);
  });
  test('эрх: засах зөвхөн бүртгүүлсэн үед', () {
    expect(canEdit(ParcelStatus.registered), isTrue);
    expect(canEdit(ParcelStatus.warehoused), isFalse);
  });
  test('эрх: хэрэглэгч админы зам руу орохгүй', () {
    expect(redirectFor(Role.user, '/admin'), '/home');
    expect(redirectFor(null, '/home'), '/login');
    expect(redirectFor(Role.admin, '/admin'), isNull);
  });
}
