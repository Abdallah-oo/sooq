import 'package:flutter/material.dart';
import 'package:sooq/core/theme/app_colors.dart';
import 'package:sooq/features/Home/presentation/views/widgets/cart_icon_button.dart';
import 'package:sooq/features/Home/presentation/views/widgets/delivery_address_button.dart';

/// Home app bar: where the order will be delivered (tap to change) + the cart.
class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  const HomeAppBar({super.key});

  static const  _barHight= 120.0;
  @override
  Widget build(BuildContext context) {
    return AppBar(
      actionsPadding: const EdgeInsets.only(top: 40),
      automaticallyImplyLeading: false,
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      toolbarHeight: _barHight,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleSpacing: 16,
      title: const Padding(padding:  EdgeInsets.only(top: 40), child: DeliveryAddressButton()),
      actions: const [CartIconButton(), SizedBox(width: 16)],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(_barHight);
}
