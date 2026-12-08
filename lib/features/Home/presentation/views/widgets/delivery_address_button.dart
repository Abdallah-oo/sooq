import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:sooq/core/routing/routes.dart';
import 'package:sooq/core/theme/app_colors.dart';
import 'package:sooq/core/theme/app_text_styles.dart';
import 'package:sooq/features/Address/presentation/cubits/addresses_cubit/addresses_cubit.dart';
import 'package:sooq/features/Address/presentation/route_args/address_route_args.dart';
import 'package:sooq/features/Home/presentation/views/widgets/address_switcher_sheet.dart';

/// "Deliver to  Home · 12 El Tahrir St" with a pin: the left side of the Home app bar.
/// Tap = switch address (or add the first one).
class DeliveryAddressButton extends StatelessWidget {
  const DeliveryAddressButton({super.key});

  Future<void> _onTap(BuildContext context, AddressesState state) async {
    final cubit = context.read<AddressesCubit>();

    if (state.actionError !=null) {
      cubit.fetchAddresses();
      return;
    }
    if (state.isLoading) return;

    if (state.addresses.isEmpty) {
      // First address: straight to the map.
      final saved = await context.push<bool>(
        Routes.addressPicker,
        extra: const AddressPickerArgs(),
      );
      if (saved == true) cubit.fetchAddresses(silent: true);
      return;
    }

    AddressSwitcherSheet.show(context);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AddressesCubit, AddressesState>(
      builder: (context, state) {
        final isLoading =
            state.isLoading && state.addresses.isEmpty;
        final current = state.current;

        final needsAddress = !isLoading &&
            state.addresses.isEmpty &&
            current == null;
        final hasFailed =
            state.actionError != null && state.addresses.isEmpty;

        final content = Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                needsAddress ? Icons.add_location_alt_rounded : Icons.location_on_rounded,
                color: AppColors.primary,
                size: 24,
              ),
            ),
            const Gap(12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    needsAddress || hasFailed ? 'Delivery address' : 'Deliver to',
                    style: AppTextStyles.caption.copyWith(color: AppColors.secondaryText),
                  ),
                  const Gap(2),
                  _MainLine(
                    isLoading: isLoading,
                    hasFailed: hasFailed,
                    needsAddress: needsAddress,
                    label: current?.label,
                    address: current?.fullAddress,
                  ),
                ],
              ),
            ),
            if (!needsAddress && !hasFailed && !isLoading)
              const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.secondaryText),
          ],
        );

        return Semantics(
          button: true,
          label: 'Delivery address',
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _onTap(context, state),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Skeletonizer(enabled: isLoading, child: content),
            ),
          ),
        );
      },
    );
  }
}

class _MainLine extends StatelessWidget {
  const _MainLine({
    required this.isLoading,
    required this.hasFailed,
    required this.needsAddress,
    required this.label,
    required this.address,
  });

  final bool isLoading;
  final bool hasFailed;
  final bool needsAddress;
  final String? label;
  final String? address;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      // Replaced by a skeleton while loading.
      return const Text('Loading your address', style: AppTextStyles.titleSmall);
    }
    if (hasFailed) {
      return Text(
        'Tap to retry',
        style: AppTextStyles.titleSmall.copyWith(color: AppColors.secondaryText),
      );
    }
    if (needsAddress) {
      return Text(
        'Add your address',
        style: AppTextStyles.titleSmall.copyWith(color: AppColors.primary),
      );
    }

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: label ?? '', style: AppTextStyles.titleSmall),
          TextSpan(
            text: '  ·  ${address ?? ''}',
            style: AppTextStyles.bodyMedium,
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
