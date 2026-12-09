import 'package:intl/intl.dart';

class AppFormatters {
  AppFormatters._();

  static final NumberFormat _idrFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp',
    decimalDigits: 0,
  );

  static String rupiah(num? amount) {
    return _idrFormat.format((amount ?? 0).round());
  }

  static String formatJakartaDateTime(dynamic isoOrDate) {
    if (isoOrDate == null) return '-';
    DateTime? parsed;
    if (isoOrDate is DateTime) {
      parsed = isoOrDate;
    } else {
      parsed = DateTime.tryParse(isoOrDate.toString());
    }
    if (parsed == null) return isoOrDate.toString();
    // Convert UTC/local timestamp to Asia/Jakarta (UTC+7)
    final jakarta = parsed.toUtc().add(const Duration(hours: 7));
    return '${DateFormat('MMM d, yyyy - HH:mm').format(jakarta)} WIB';
  }

  static String formatShortDate(dynamic isoOrDate) {
    if (isoOrDate == null) return '-';
    final parsed = isoOrDate is DateTime ? isoOrDate : DateTime.tryParse(isoOrDate.toString());
    if (parsed == null) return isoOrDate.toString();
    final jakarta = parsed.toUtc().add(const Duration(hours: 7));
    return DateFormat('MMM d, yyyy').format(jakarta);
  }
}
