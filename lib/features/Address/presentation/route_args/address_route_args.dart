import 'package:latlong2/latlong.dart';
import 'package:sooq/features/Address/data/models/address_model.dart';

class AddressPickerArgs {
  const AddressPickerArgs({this.editing});

  final AddressModel? editing;
}

class AddressFormArgs {
  const AddressFormArgs({required this.location, required this.resolvedAddress, this.editing});

  final LatLng location;

  final String resolvedAddress;
  final AddressModel? editing;
}
