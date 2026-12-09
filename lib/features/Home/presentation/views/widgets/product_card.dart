import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:gap/gap.dart';
import 'package:sooq/core/theme/app_colors.dart';
import 'package:sooq/core/theme/app_text_styles.dart';
import 'package:sooq/core/utils/custom_text.dart';
import 'package:sooq/core/widgets/app_network_image.dart';
import 'package:sooq/features/Cart/presentation/cubits/cart_cubit.dart';
import 'package:sooq/features/Favorite/presentation/cubit/favorites_cubit.dart';
import 'package:sooq/features/Favorite/presentation/views/widgets/favorite_btn.dart';
import 'package:sooq/features/Home/data/models/product_model.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product});

  final ProductModel product;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 155,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppColors.shadowMd,
        ),
        child: Column(

          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ProductModel image
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              child: Stack(
                children: [
                  Container(
                    height: 110,
                    width: double.infinity,
                    color: AppColors.primaryLight.withOpacity(0.2),
                    padding: const EdgeInsets.all(12),
                    child: AppNetworkImage(product.imageUrl, cacheWidth: 300),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: FavoriteButton(
                      cubit: context.read<FavoritesCubit>(),
                      product: product,
                      size: 30,
                      backgroundColor: AppColors.white,
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CustomText(text: product.name, style: AppTextStyles.labelLarge),

                  const Gap(4),

                  // Rating row
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, size: 14, color: Color(0xFFFFA726)),
                      const Gap(3),
                      CustomText(
                        text: product.rating.toStringAsFixed(1),
                        style: AppTextStyles.bodySmall.copyWith(color: AppColors.secondary),
                      ),
                      const Gap(4),
                      CustomText(text: '(${product.votes})', style: AppTextStyles.caption.copyWith(color: AppColors.secondaryText)),
                    ],
                  ),
                  const Gap(8),

                  // Price + Add/Remove
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      CustomText(
                        text: 'EGP${product.price.toStringAsFixed(0)}',
                        style: AppTextStyles.titleSmall.copyWith(color: AppColors.primary),
                      ),

                      BlocBuilder<CartCubit, CartState>(
                        builder: (context, state) {
                          final qty = context.read<CartCubit>().quantityOf(product);
                          return qty == 0
                              ? _AddButton(product: product)
                              : _QuantityControl(product: product, quantity: qty);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class _AddButton extends StatelessWidget {
  const _AddButton({required this.product});
  final ProductModel product;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.read<CartCubit>().addItem(product),
      child: Container(
        width: 28,
        height: 28,
        decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
        child: const Icon(Icons.add, color: AppColors.white, size: 18),
      ),
    );
  }
}

class _QuantityControl extends StatelessWidget {
  const _QuantityControl({required this.product, required this.quantity});
  final ProductModel product;
  final int quantity;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: () => context.read<CartCubit>().removeItem(product),
            child: Icon(
              quantity > 1 ? Icons.remove : Icons.delete_outline_rounded,
              size: 16,
              color: AppColors.primary,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              '$quantity',
              style: AppTextStyles.labelLarge.copyWith(color: AppColors.primary),
            ),
          ),
          GestureDetector(
            onTap: () => context.read<CartCubit>().addItem(product),
            child: const Icon(Icons.add, size: 16, color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}
