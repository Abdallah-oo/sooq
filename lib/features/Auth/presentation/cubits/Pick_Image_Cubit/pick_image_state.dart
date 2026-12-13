part of 'pick_image_cubit.dart';

@immutable
sealed class PickImageState {
  const PickImageState();
}

final class PickImageInitial extends PickImageState {
  const PickImageInitial();
}

final class PickImageLoading extends PickImageState {
  const PickImageLoading();
}

final class PickImageSuccess extends PickImageState {
  final File imageFile;

  const PickImageSuccess({required this.imageFile});
}

final class PickImageFailure extends PickImageState {
  final String errorMessage;

  const PickImageFailure({required this.errorMessage});
}

final class PickImageDeleted extends PickImageState {
  const PickImageDeleted();
}
