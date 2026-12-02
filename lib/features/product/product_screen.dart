import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/product.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/product_repository.dart';
import '../../data/repositories/user_repository.dart';
import 'widgets/allergen_section.dart';
import 'widgets/nutrition_table.dart';
import 'widgets/product_header.dart';
import 'widgets/product_style.dart';
import 'widgets/section_card.dart';
import 'widgets/fade_slide_in.dart';
import 'widgets/highlighted_text.dart';

// ---------------------------------------------------------------------------
// Veri: Firebase'e sadece repository'ler dokunur, burada onları çağırıyoruz.
// ---------------------------------------------------------------------------

/// Scanner'dan gelen barkodun veri setinde olabilecek yazılışları.
/// İlk eleman her zaman okunan barkodun kendisi.
List<String> _barcodeCandidates(String raw) {
  final code = raw.replaceAll(RegExp(r'\D'), ''); // sadece rakamlar
  if (code.isEmpty) return [raw.trim()];

  final stripped = code.replaceFirst(
    RegExp(r'^0+'),
    '',
  ); // baştaki sıfırları at
  final result = <String>{code};

  if (stripped.isNotEmpty) {
    result.add(stripped);
    // EAN-8, UPC-A (12), EAN-13 (13), GTIN-14 uzunluklarına sıfırla tamamla
    for (final len in const [8, 12, 13, 14]) {
      if (stripped.length <= len) result.add(stripped.padLeft(len, '0'));
    }
  }
  return result.toList();
}

/// Barkoddan ürün (hiçbir yazılışta yoksa null).
final _productProvider = FutureProvider.family<Product?, String>((
  ref,
  barcode,
) async {
  final repo = ref.watch(productRepositoryProvider);
  for (final candidate in _barcodeCandidates(barcode)) {
    final product = await repo.getByBarcode(candidate);
    if (product != null) return product;
  }
  return null;
});

/// Kullanıcının seçtiği alerjenler (giriş yoksa boş liste).
final _allergensProvider = StreamProvider<List<String>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(const <String>[]);
  return ref.watch(userRepositoryProvider).watchAllergens(user.uid);
});

// ---------------------------------------------------------------------------
// Ekran (pop-up)
// ---------------------------------------------------------------------------

/// Router `/product/:barcode` adresinden barkodu ayıklayıp buraya verir.
/// Şeffaf bir sayfa olarak açılır, bu yüzden ekranın ortasında kart gibi durur.
class ProductScreen extends ConsumerStatefulWidget {
  const ProductScreen({super.key, required this.barcode});

  final String barcode;

  @override
  ConsumerState<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends ConsumerState<ProductScreen> {
  @override
  void initState() {
    super.initState();
    // Ürün bulunup giriş yapılmışsa taramayı geçmişe yazar (home "son taramalar").
    ref.listenManual(_productProvider(widget.barcode), (_, next) {
      final product = next.value;
      final user = ref.read(authRepositoryProvider).currentUser;
      if (product == null || user == null) return;
      ref
          .read(userRepositoryProvider)
          .addToHistory(user.uid, barcode: product.barcode, name: product.name)
          .ignore(); // geçmiş yazılamazsa ürün sayfası yine de açılsın
    }, fireImmediately: true);
  }

  @override
  Widget build(BuildContext context) {
    final barcode = widget.barcode;
    final product = ref.watch(_productProvider(barcode));
    final myAllergens = ref.watch(_allergensProvider).value ?? const <String>[];
    final maxHeight = MediaQuery.sizeOf(context).height * 0.8;

    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 480, maxHeight: maxHeight),
            child: Material(
              color: ProductColors.bg,
              borderRadius: BorderRadius.circular(28),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  product.when(
                    loading: () => const SizedBox(
                      height: 220,
                      width: double.infinity,
                      child: Center(
                        child: CircularProgressIndicator(
                          color: ProductColors.primary,
                        ),
                      ),
                    ),
                    error: (_, __) => _Message(
                      text: 'Ürün yüklenemedi.',
                      actionLabel: 'Tekrar dene',
                      onAction: () => ref.invalidate(_productProvider(barcode)),
                    ),
                    data: (p) => p == null
                        ? _Message(
                            text: 'Bu ürün ($barcode) veritabanında bulunamadı.',
                          )
                        : _ProductBody(product: p, myAllergens: myAllergens),
                  ),
                  // Sağ üstte kapatma butonu
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Material(
                      color: Colors.white,
                      shape: const CircleBorder(),
                      elevation: 2,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => context.pop(),
                        child: const Padding(
                          padding: EdgeInsets.all(8),
                          child: Icon(
                            Icons.close,
                            size: 22,
                            color: ProductColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProductBody extends StatelessWidget {
  const _ProductBody({required this.product, required this.myAllergens});

  final Product product;
  final List<String> myAllergens;

  @override
  Widget build(BuildContext context) {
    final mine = myAllergens.map((e) => e.trim().toLowerCase()).toSet();
    final conflicts = product.conflictingWith(myAllergens);

    // Serbest yazılan ("Other") alerjenleri içindekiler metninde de ara.
    final lowerIng = product.ingredients.toLowerCase();
    final ingredientHits = myAllergens.where((a) {
      final k = a.trim().toLowerCase();
      return k.length >= 3 && lowerIng.contains(k) && !conflicts.contains(a);
    }).toList();
    final allConflicts = [...conflicts, ...ingredientHits];

    return ListView(
      // İçerik kısaysa kart da kısa olsun, uzunsa kendi içinde kaysın.
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        FadeSlideIn(child: ProductHeader(product: product)),
        if (myAllergens.isNotEmpty) ...[
          const SizedBox(height: 16),
          FadeSlideIn(
            delay: const Duration(milliseconds: 100),
            child: AllergenBanner(conflicts: allConflicts),
          ),
        ],
        const SizedBox(height: 20),
        FadeSlideIn(
          delay: const Duration(milliseconds: 200),
          child: SectionCard(
            title: 'Alerjenler',
            child: ProductAllergens(product: product, mine: mine),
          ),
        ),
        const SizedBox(height: 16),
        FadeSlideIn(
          delay: const Duration(milliseconds: 300),
          child: SectionCard(
            title: 'İçindekiler',
            child: product.ingredients.isEmpty
                ? const Text(
                    'İçerik bilgisi bulunamadı.',
                    style: TextStyle(
                      fontSize: 14,
                      color: ProductColors.textSecondary,
                    ),
                  )
                : HighlightedText(text: product.ingredients, terms: mine),
          ),
        ),
        const SizedBox(height: 16),
        FadeSlideIn(
          delay: const Duration(milliseconds: 400),
          child: SectionCard(
            title: 'Besin Değerleri (100 g)',
            child: NutritionTable(product),
          ),
        ),
      ],
    );
  }
}

/// Yüklenemedi / ürün bulunamadı mesajı (+ isteğe bağlı buton).
class _Message extends StatelessWidget {
  const _Message({required this.text, this.actionLabel, this.onAction});

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    // Center kullanmıyoruz: pop-up içinde Center tüm yüksekliğe yayılırdı.
    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 56, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                color: ProductColors.textSecondary,
              ),
            ),
            if (actionLabel != null)
              TextButton(
                onPressed: onAction,
                child: Text(
                  actionLabel!,
                  style: const TextStyle(color: ProductColors.primaryDark),
                ),
              ),
          ],
        ),
      ),
    );
  }
}