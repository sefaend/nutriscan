import 'package:flutter/material.dart';

import '../../../data/models/product.dart';
import 'product_style.dart';

class _Spec {
  const _Spec(
    this.label,
    this.value,
    this.unit,
    this.max, {
    this.low,
    this.high,
    this.sub = false,
  });

  final String label;
  final double? value;
  final String unit;
  final double max; // bar'ın tamamen dolu sayıldığı değer
  final double? low; // ≤ low: yeşil
  final double? high; // > high: kırmızı
  final bool sub;

  Color get color {
    final v = value;
    if (v == null || low == null || high == null) return ProductColors.primary;
    if (v <= low!) return const Color(0xFF16A34A);
    if (v <= high!) return ProductColors.warning;
    return ProductColors.danger;
  }
}

/// 100 g başına besin değerleri: bar + trafik ışığı rengi.
class NutritionTable extends StatelessWidget {
  const NutritionTable(this.product, {super.key});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final specs = <_Spec>[
      _Spec('Enerji', product.energyKcal, 'kcal', 900),
      _Spec('Yağ', product.fat, 'g', 35, low: 3, high: 17.5),
      _Spec(
        'Doymuş yağ',
        product.saturatedFat,
        'g',
        10,
        low: 1.5,
        high: 5,
        sub: true,
      ),
      _Spec('Karbonhidrat', product.carbs, 'g', 100),
      _Spec('Şeker', product.sugars, 'g', 45, low: 5, high: 22.5, sub: true),
      _Spec('Lif', product.fiber, 'g', 15),
      _Spec('Protein', product.protein, 'g', 30),
      _Spec('Tuz', product.salt, 'g', 3, low: 0.3, high: 1.5),
    ];

    if (specs.every((s) => s.value == null)) {
      return const Text(
        'Besin değeri bilgisi bulunamadı.',
        style: TextStyle(fontSize: 14, color: ProductColors.textSecondary),
      );
    }

    return Column(
      children: [for (var i = 0; i < specs.length; i++) _row(specs[i], i)],
    );
  }

  Widget _row(_Spec s, int index) {
    final known = s.value != null;
    return Padding(
      padding: EdgeInsets.only(top: 8, bottom: 8, left: s.sub ? 14 : 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                s.label,
                style: TextStyle(
                  fontSize: 14,
                  color: ProductColors.textSecondary,
                  fontStyle: s.sub ? FontStyle.italic : FontStyle.normal,
                ),
              ),
              Text(
                known ? '${_fmt(s.value!)} ${s.unit}' : 'Bilgi yok',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: known ? FontWeight.w700 : FontWeight.w500,
                  color: known
                      ? ProductColors.textPrimary
                      : ProductColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TweenAnimationBuilder<double>(
            tween: Tween(
              begin: 0,
              end: known ? (s.value! / s.max).clamp(0.0, 1.0) : 0,
            ),
            duration: Duration(milliseconds: 600 + index * 100),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: known ? v : 0,
                minHeight: 8,
                backgroundColor: ProductColors.border,
                valueColor: AlwaysStoppedAnimation(s.color),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
}
