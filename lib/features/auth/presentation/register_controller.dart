import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/media/image_picker_service.dart';

@immutable
class RegisterFormState {
  const RegisterFormState({
    this.accepted = true,
    this.obscurePass = true,
    this.obscureConfirm = true,
    this.isStudent = true,
    this.idImage,
    this.profileImage,
  });

  final bool accepted;
  final bool obscurePass;
  final bool obscureConfirm;
  final bool isStudent;
  final File? idImage;
  final File? profileImage;

  RegisterFormState copyWith({
    bool? accepted,
    bool? obscurePass,
    bool? obscureConfirm,
    bool? isStudent,
    File? idImage,
    File? profileImage,
    bool clearIdImage = false,
  }) => RegisterFormState(
    accepted: accepted ?? this.accepted,
    obscurePass: obscurePass ?? this.obscurePass,
    obscureConfirm: obscureConfirm ?? this.obscureConfirm,
    isStudent: isStudent ?? this.isStudent,
    idImage: clearIdImage ? null : idImage ?? this.idImage,
    profileImage: profileImage ?? this.profileImage,
  );
}

class RegisterController extends ChangeNotifier {
  RegisterController({required ImagePickerService picker}) : _picker = picker;

  final ImagePickerService _picker;
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmController = TextEditingController();
  RegisterFormState state = const RegisterFormState();

  void setStudent(bool value) => _update(state.copyWith(isStudent: value));
  void togglePassword() => _update(
        state.copyWith(obscurePass: !state.obscurePass),
      );
  void toggleConfirmPassword() => _update(
        state.copyWith(obscureConfirm: !state.obscureConfirm),
      );
  void setAccepted(bool value) => _update(state.copyWith(accepted: value));
  void removeIdImage() => _update(state.copyWith(clearIdImage: true));

  Future<String?> pickIdImage(ImageSource source) async {
    return _pick(source, (file) => state.copyWith(idImage: file));
  }

  Future<String?> pickProfileImage(ImageSource source) async {
    return _pick(source, (file) => state.copyWith(profileImage: file));
  }

  Future<String?> _pick(
    ImageSource source,
    RegisterFormState Function(File file) update,
  ) async {
    try {
      final file = await _picker.pick(source: source);
      if (file == null) return null;
      if (await file.length() > 5 * 1024 * 1024) return 'imageTooLarge';
      _update(update(file));
      return null;
    } catch (_) {
      return 'imageAccessError';
    }
  }

  String? validate() {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final pass = passwordController.text;
    final confirm = confirmController.text;
    if (name.isEmpty || email.isEmpty) return 'registerNameEmailRequired';
    if (pass.isEmpty || confirm.isEmpty) return 'registerPasswordRequired';
    if (pass.length < 6) return 'registerPasswordLength';
    if (pass != confirm) return 'registerPasswordsMismatch';
    if (state.idImage == null) return 'registerIdRequired';
    return null;
  }

  void _update(RegisterFormState next) {
    state = next;
    notifyListeners();
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmController.dispose();
    super.dispose();
  }
}
