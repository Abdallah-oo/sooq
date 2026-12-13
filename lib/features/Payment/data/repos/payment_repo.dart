import 'package:dartz/dartz.dart';
import 'package:sooq/core/services/supabase/errors/supabase_error.dart';
import 'package:sooq/features/Payment/data/models/payment_session.dart';

abstract interface class PaymentRepo {
  Future<Either<SupabaseError, PaymentSession>> createSession(String orderId);
}
