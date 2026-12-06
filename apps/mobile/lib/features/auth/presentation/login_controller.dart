import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_repository_impl.dart';
import '../domain/auth_repository.dart';
import 'session_controller.dart';

class LoginState {
  const LoginState({this.otp, this.busy = false, this.error});

  final OtpRequestResult? otp;
  final bool busy;
  final Object? error;
}

class LoginController extends Notifier<LoginState> {
  @override
  LoginState build() => const LoginState();

  /// true — код отправлен, можно переходить к вводу.
  Future<bool> requestCode(String phone, {OtpChannel channel = OtpChannel.whatsapp}) async {
    state = LoginState(otp: state.otp, busy: true);
    try {
      final otp = await ref.read(authRepositoryProvider).requestOtp(phone, channel: channel);
      state = LoginState(otp: otp);
      return true;
    } catch (e) {
      state = LoginState(otp: state.otp, error: e);
      return false;
    }
  }

  Future<void> verify(String code) async {
    final otp = state.otp;
    if (otp == null || state.busy) return;
    state = LoginState(otp: otp, busy: true);
    try {
      final profile = await ref.read(authRepositoryProvider).verifyOtp(otp.phone, code);
      state = const LoginState();
      ref.read(sessionProvider.notifier).signedIn(profile);
    } catch (e) {
      state = LoginState(otp: otp, error: e);
    }
  }
}

final loginControllerProvider = NotifierProvider<LoginController, LoginState>(LoginController.new);
