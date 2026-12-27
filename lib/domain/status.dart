enum ParcelStatus {
  registered('Бүртгүүлсэн'),
  warehoused('Агуулахад ирсэн'),
  shipping('Тээвэрлэж байна'),
  arrived('УБ-д ирсэн'),
  delivered('Олгосон');

  const ParcelStatus(this.label);
  final String label;

  ParcelStatus? get next =>
      this == delivered ? null : ParcelStatus.values[index + 1];
}

/// Алдааны мессеж буцаана. null бол шилжиж болно.
String? checkAdvance(ParcelStatus from, ParcelStatus to, double? weightKg) {
  if (from.next != to) return 'Зөвхөн дараагийн шат руу шилжинэ';
  if (to == ParcelStatus.shipping && weightKg == null) {
    return 'Эхлээд жинг бүртгэнэ үү';
  }
  return null;
}

bool canEdit(ParcelStatus s) => s == ParcelStatus.registered;
bool canWeigh(ParcelStatus s) => s == ParcelStatus.warehoused;
