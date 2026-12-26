enum CargoStatus {
  registered,
  arrived,
  inTransit,
  atHub,
  delivered;

  static CargoStatus fromName(String value) =>
      CargoStatus.values.firstWhere((status) => status.name == value);

  String get label => switch (this) {
    CargoStatus.registered => 'Бүртгүүлсэн',
    CargoStatus.arrived => 'Агуулахад ирсэн',
    CargoStatus.inTransit => 'Тээвэрлэж байна',
    CargoStatus.atHub => 'УБ-д ирсэн',
    CargoStatus.delivered => 'Олгосон',
  };

  CargoStatus? get next {
    final index = CargoStatus.values.indexOf(this);
    if (index == CargoStatus.values.length - 1) {
      return null;
    }
    return CargoStatus.values[index + 1];
  }
}

class CargoRules {
  CargoRules._();

  static int tariffForStudentCode(String studentCode) {
    final code = studentCode.trim();
    final digit =
        int.tryParse(code.isEmpty ? '' : code.substring(code.length - 1)) ?? 0;
    return 2500 + digit * 100;
  }

  static int calculatePrice(double weightKg, int tariff) {
    final price = (weightKg * tariff).round();
    return price < 3000 ? 3000 : price;
  }

  static bool validWeight(double weight) =>
      weight.isFinite && weight > 0 && weight <= 1000;

  static const studentCode = String.fromEnvironment(
    'STUDENT_CODE', defaultValue: '22b1num0045',
  );

  static int get tariff => tariffForStudentCode(studentCode);

  static bool canEditOrDelete(CargoStatus status) =>
      status == CargoStatus.registered;

  static bool canSetWeight(CargoStatus status) => status == CargoStatus.arrived;

  static bool canAdvance(CargoStatus from, CargoStatus to) => from.next == to;
}
