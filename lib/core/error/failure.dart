class Failure {
  const Failure(this.message, {this.code});

  final String message;
  final String? code;

  factory Failure.fromObject(Object error) {
    if (error is Failure) return error;
    return Failure(error.toString(), code: 'unexpected_error');
  }
}

class PermissionFailure extends Failure {
  const PermissionFailure(super.message) : super(code: 'permission_denied');
}

class StorageFailure extends Failure {
  const StorageFailure(super.message) : super(code: 'storage_error');
}
