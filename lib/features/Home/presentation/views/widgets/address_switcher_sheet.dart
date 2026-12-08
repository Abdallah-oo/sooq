import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:sooq/core/routing/routes.dart';
import 'package:sooq/core/theme/app_colors.dart';
import 'package:sooq/core/theme/app_text_styles.dart';
import 'package:sooq/core/utils/custom_button.dart';
import 'package:sooq/core/utils/custom_text.dart';
import 'package:sooq/core/utils/di/get_it.dart';
import 'package:sooq/core/utils/snack_bar.dart';
import 'package:sooq/features/Address/data/models/address_model.dart';
import 'package:sooq/features/Address/presentation/cubits/addresses_cubit/addresses_cubit.dart';
import 'package:sooq/features/Address/presentation/route_args/address_route_args.dart';

/// Bottom sheet to pick where the order goes, without leaving Home.
abstract final class AddressSwitcherSheet {
  static Future<void> show(BuildContext context) {
    final router = GoRouter.of(context);
    final cubit = getIt<AddressesCubit>();

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => BlocProvider.value(
        value: cubit,
        child: _SheetContent(
          onAdd: () async {
            Navigator.of(sheetContext).pop();
            final saved = await router.push<bool>(
              Routes.addressPicker,
              extra: const AddressPickerArgs(),
            );
            if (saved == true) cubit.fetchAddresses(silent: true);
          },
          onManage: () async {
            Navigator.of(sheetContext).pop();
            await router.push(Routes.addresses);
            // Addresses may have been edited, deleted or re-defaulted meanwhile.
            cubit.fetchAddresses(silent: true);
          },
        ),
      ),
    );
  }
}

class _SheetContent extends StatelessWidget {
  const _SheetContent({required this.onAdd, required this.onManage});

  final VoidCallback onAdd;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.6;

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 8, 8),
            child: Row(
              children: [
                const Expanded(
                  child: CustomText(text: 'Deliver to', style: AppTextStyles.titleLarge),
                ),
                TextButton(onPressed: onManage, child: const Text('Manage')),
              ],
            ),
          ),
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeight),
              child: BlocBuilder<AddressesCubit, AddressesState>(
                builder: (context, state) {
                  final current = state.current;

                  return AbsorbPointer(
                    absorbing: state.isMutating,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 150),
                      opacity: state.isMutating ? 0.5 : 1,
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: state.addresses.length,
                        separatorBuilder: (_, __) => const Gap(10),
                        itemBuilder: (context, index) {
                          final address = state.addresses[index];
                          return _AddressTile(
                            address: address,
                            selected: address.id == current?.id,
                            onTap: () => _select(context, address),
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: SizedBox(
              width: double.infinity,
              child: CustomButton(
                radius: 16,
                padding: const EdgeInsets.symmetric(vertical: 14),
                onPressed: onAdd,
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_location_alt_outlined, color: AppColors.white, size: 20),
                    Gap(8),
                    CustomText(text: 'Add new address', style: AppTextStyles.button),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _select(BuildContext context, AddressModel address) async {
    final state = context.read<AddressesCubit>().state;
    await context.read<AddressesCubit>().setDefault(address.id);
    if (!context.mounted) return;

    if (state.actionError != null) {
      CustomSnackBar.error(context, state.actionError??'');
    } else {
      Navigator.of(context).pop();
    }
  }
}

class _AddressTile extends StatelessWidget {
  const _AddressTile({required this.address, required this.selected, required this.onTap});

  final AddressModel address;
  final bool selected;
  final VoidCallback onTap;

  IconData get _icon => switch (address.label) {
    'Home' => Icons.home_rounded,
    'Work' => Icons.work_rounded,
    _ => Icons.location_on_rounded,
  };

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryLight.withValues(alpha: 0.35) : AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(_icon, color: AppColors.primary, size: 22),
                ),
                const Gap(12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CustomText(text: address.label, style: AppTextStyles.titleSmall),
                      const Gap(2),
                      CustomText(
                        text: address.fullAddress,
                        maxLines: 2,
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                  ),
                ),
                const Gap(8),
                Icon(
                  selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                  color: selected ? AppColors.primary : AppColors.grey300,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
