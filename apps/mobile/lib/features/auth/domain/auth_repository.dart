import '../../profile/domain/profile.dart';

enum OtpChannel { whatsapp, sms }

class OtpRequestResult {
  const OtpRequestResult({required this.phone, required this.channel, required this.codeLength, required this.resendAfter});

  factory OtpRequestResult.fromJson(Map<String, dynamic> j) => OtpRequestResult(
        phone: j['phone'] as String,
        channel: j['channel'] == 'sms' ? OtpChannel.sms : OtpChannel.whatsapp,
        codeLength: j['code_length'] as int? ?? 6,
        resendAfter: j['resend_after'] as int? ?? 60,
      );

  final String phone;
  final OtpChannel channel;
  final int codeLength;
  final int resendAfter;
}

abstract interface class AuthRepository {
  Future<bool> hasSession();
  Future<OtpRequestResult> requestOtp(String phone, {OtpChannel channel = OtpChannel.whatsapp});

  /// Проверяет код, сохраняет токены, возвращает профиль.
  Future<Profile> verifyOtp(String phone, String code);
  Future<void> logout();
}
