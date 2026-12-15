import 'package:url_launcher/url_launcher.dart';

/// What happened when the app asked the phone to dial.
enum PhoneCallResult {
  /// The dialer opened with the number filled in.
  opened,

  /// The account has no phone number to call.
  noNumber,

  /// The phone has nothing that can place a call (a tablet, for instance), or
  /// the launch was refused.
  cannotCall,
}

/// Leaves the app and opens the phone's own dialer with a number filled in.
///
/// The number comes from the API. Numbers are stored locally (`01xxxxxxxxx`),
/// so a local one is given its country code here; anything that already carries
/// one is left alone. Nothing is dialled by the app itself: the passenger
/// presses call in the phone's own dialer.
class PhoneCall {
  const PhoneCall._();

  /// Egypt, because that is where the fleet runs.
  static const countryCode = '+20';

  /// A `tel:`-safe number, or an empty string when there is nothing to dial.
  static String normalize(String? raw) {
    if (raw == null) return '';
    var digits = raw.replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.isEmpty) return '';
    if (digits.startsWith('00')) digits = '+${digits.substring(2)}';
    if (digits.startsWith('+')) return digits;
    if (digits.startsWith('0')) return '$countryCode${digits.substring(1)}';
    if (digits.length <= 10) return '$countryCode$digits';
    return '+$digits';
  }

  static Future<PhoneCallResult> open(String? raw) async {
    final number = normalize(raw);
    if (number.isEmpty) return PhoneCallResult.noNumber;
    final uri = Uri(scheme: 'tel', path: number);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      return opened ? PhoneCallResult.opened : PhoneCallResult.cannotCall;
    } on Exception {
      // No dialer on the device, or the platform refused the intent.
      return PhoneCallResult.cannotCall;
    }
  }
}
