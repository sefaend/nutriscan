import 'package:flutter/material.dart';

import '../../../data/models/product.dart';
import 'product_style.dart';

class ProductHeader extends StatelessWidget {
  const ProductHeader({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final subtitle = [
      if (product.brand.isNotEmpty) product.brand,
      if (product.quantity.isNotEmpty) product.quantity,
    ].join(' • ');
    final grade = product.nutriScore?.toUpperCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Hero(
          // Tarama/geçmiş listesindeki görsele de aynı tag'i verirsen uçarak gelir.
          tag: 'product-${product.barcode}',
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Container(
              height: 220,
              width: double.infinity,
              color: ProductColors.card,
              child: _image(product.imageUrl),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          product.name,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: ProductColors.textPrimary,
          ),
        ),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 14,
              color: ProductColors.textSecondary,
            ),
          ),
        ],
        if (grade != null || product.novaGroup != null) ...[
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (grade != null) _NutriStrip(grade: grade),
              const Spacer(),
              if (product.novaGroup != null)
                _Pill(
                  'NOVA ${product.novaGroup}',
                  _novaColor(product.novaGroup!),
                ),
            ],
          ),
        ],
      ],
    );
  }

  static Widget _image(String? url) {
    const placeholder = Center(
      child: Text('🍽️', style: TextStyle(fontSize: 56)),
    );
    if (url == null || url.isEmpty) return placeholder;
    return Image.network(
      url,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => placeholder,
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : placeholder,
    );
  }

  static Color _novaColor(int group) => switch (group) {
    1 || 2 => const Color(0xFF16A34A),
    3 => ProductColors.warning,
    _ => ProductColors.danger,
  };
}

Color nutriColor(String grade) => switch (grade) {
  'A' => const Color(0xFF16A34A),
  'B' => const Color(0xFF65A30D),
  'C' => ProductColors.warning,
  'D' => const Color(0xFFEA580C),
  _ => ProductColors.danger,
};

class _NutriStrip extends StatelessWidget {
  const _NutriStrip({required this.grade});

  final String grade;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        for (final g in const ['A', 'B', 'C', 'D', 'E'])
          AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeOutBack,
            margin: const EdgeInsets.only(right: 3),
            width: g == grade ? 40 : 28,
            height: g == grade ? 40 : 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: g == grade
                  ? nutriColor(g)
                  : nutriColor(g).withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(g == grade ? 12 : 8),
            ),
            child: Text(
              g,
              style: TextStyle(
                fontSize: g == grade ? 20 : 13,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text, this.color);

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}
