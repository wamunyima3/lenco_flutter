import 'package:lenco_flutter/src/utils/json_reader.dart';
import 'package:lenco_flutter/src/utils/lenco_phone.dart';

/// Mobile money operators Lenco supports.
enum MobileMoneyOperator implements WireEnum {
  /// Airtel, in Zambia and Malawi.
  airtel('airtel', 'Airtel Money'),

  /// MTN, in Zambia.
  mtn('mtn', 'MTN MoMo'),

  /// TNM, in Malawi.
  tnm('tnm', 'TNM Mpamba'),

  /// Zamtel, in Zambia.
  zamtel('zamtel', 'Zamtel Money'),

  /// Lenco Money, in Zambia.
  lencoMoney('lenco-money', 'Lenco Money');

  const MobileMoneyOperator(this.value, this.displayName);

  @override
  final String value;

  /// Name to show to customers.
  final String displayName;

  /// Guesses the operator from a phone number's prefix.
  ///
  /// Returns null when the prefix is not recognised. Numbers can be ported or
  /// newly allocated, so let the customer change the result.
  static MobileMoneyOperator? detect(String phone, {String country = 'zm'}) {
    final local = LencoPhone.normalize(phone, country: country);
    if (local.length < 3) return null;
    return switch ((country.toLowerCase(), local.substring(0, 3))) {
      ('zm', '097' || '077' || '057') => airtel,
      ('zm', '096' || '076' || '056') => mtn,
      ('zm', '095' || '075' || '055') => zamtel,
      ('mw', '099' || '098') => airtel,
      ('mw', '088') => tnm,
      _ => null,
    };
  }
}
