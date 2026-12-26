class Validators {
  Validators._();

  static String? phone(String? value) {
    final phone = value?.trim() ?? '';
    if (!RegExp(r'^6[0-9]{7}$|^7[0-9]{7}$|^8[0-9]{7}$|^9[0-9]{7}$')
        .hasMatch(phone)) {
      return 'Утас 8 оронтой, 6–9-өөр эхэлнэ';
    }
    return null;
  }

  static String? password(String? value) {
    if ((value ?? '').length < 6) {
      return 'Нууц үг хамгийн багадаа 6 тэмдэгт';
    }
    return null;
  }

  static String? trackingCode(String? value) {
    final code = value?.trim().toUpperCase() ?? '';
    if (code.length < 8 || code.length > 20) {
      return 'Трак код 8–20 тэмдэгт байх ёстой';
    }
    if (!RegExp(r'^[A-Z0-9]+$').hasMatch(code)) {
      return 'Зөвхөн латин үсэг, тоо';
    }
    return null;
  }

  static String? requiredText(String? value, String message) {
    if ((value ?? '').trim().isEmpty) {
      return message;
    }
    return null;
  }
}
