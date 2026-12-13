part of 'addresses_cubit.dart';

class AddressesState {
  const AddressesState({
    this.isLoading = false,
    this.isMutating = false,
    this.addresses = const [],
    this.loadError,
    this.actionError,
  });

  final bool isLoading;

  final bool isMutating;
  final List<AddressModel> addresses;

  final String? loadError;

  final String? actionError;

  AddressModel? get defaultAddress {
    for (final address in addresses) {
      if (address.isDefault) return address;
    }
    return null;
  }

  AddressModel? get current {
    for (final address in addresses) {
      if (address.isDefault) return address;
    }
    return addresses.isEmpty ? null : addresses.first;
  }

  AddressesState copyWith({
    bool? isLoading,
    bool? isMutating,
    List<AddressModel>? addresses,
    String? loadError,
    String? actionError,
  }) {
    return AddressesState(
      isLoading: isLoading ?? this.isLoading,
      isMutating: isMutating ?? this.isMutating,
      addresses: addresses ?? this.addresses,
      loadError: loadError,
      actionError: actionError,
    );
  }
}
