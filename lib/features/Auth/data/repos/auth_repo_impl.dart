import 'package:dartz/dartz.dart';
import 'package:sooq/core/services/notifications/push_notification_service.dart';
import 'package:sooq/core/services/supabase/supabase_auth_services.dart';
import 'package:sooq/core/services/supabase/errors/supabase_error.dart';
import 'package:sooq/features/Auth/data/repos/auth_repo.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuthRepoImpl implements AuthRepo {
  final AuthService _authService;
  final PushNotificationService _push;

  AuthRepoImpl(this._authService, this._push);

  @override
  Future<Either<SupabaseError, User>> login({
    required String email,
    required String password,
  }) async {
    try {
      final respons = await _authService.logIn(email, password);
      return Right(respons);
    } catch (e) {
      return Left(SupabaseError(message: '$e'));
    }
  }

  @override
  Future<Either<SupabaseError, User>> signup({
    required String name,
    required String email,
    required String password,
  }) async{
   try {
      final respons = await _authService.signUp(
        name: name,
        email: email,
        password: password,
      );
      return Right(respons);
    } catch (e) {
      return Left(SupabaseError(message: '$e'));
    }
  }

  @override
  Future<Either<SupabaseError, Unit>> signOut() async {
    try {
      // First (while still signed in): this phone must stop receiving this customer's pushes.
      await _push.unregisterDevice();
      await _authService.signOut();
      return const Right(unit);
    } catch (e) {
      return Left(SupabaseError(message: '$e'));
    }
  }
}
