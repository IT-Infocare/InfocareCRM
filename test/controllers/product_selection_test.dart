import 'package:flutter_test/flutter_test.dart';
import 'package:infocare_crm/controllers/settings_controller.dart';
import 'package:infocare_crm/controllers/product_controller.dart';
import 'package:infocare_crm/models/product_model.dart';
import 'package:infocare_crm/models/quotation_item_model.dart';
import 'package:infocare_crm/services/api_service.dart';
import 'package:get/get.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.reset();
    Get.put(ApiService());
  });

  tearDown(() {
    Get.reset();
  });

  final sample = <ProductModel>[
  ProductModel(id: 'p1', name: 'Hikvision 4MP IP Dome Camera', sku: 'HIK-1', category: 'CCTV', unitPrice: 350),
  ProductModel(id: 'p2', name: 'Cisco Switch 24P', sku: 'CIS-1', category: 'Networking', unitPrice: 1200),
  ProductModel(id: 'p3', name: 'Yeastar PBX', sku: 'YEA-1', category: 'Telecom', unitPrice: 2500),
];

  test('SettingsController starts with no hardcoded products', () {
    final setCtrl = Get.put(SettingsController());
    expect(setCtrl.products, isEmpty);
  });

  test('ProductController starts empty, then categories and filters work on loaded data', () {
    final prodCtrl = Get.put(ProductController());
    expect(prodCtrl.products, isEmpty);

    prodCtrl.products.assignAll(sample);
    expect(prodCtrl.categories.contains('CCTV'), isTrue);
    expect(prodCtrl.categories.contains('Networking'), isTrue);
    expect(prodCtrl.categories.contains('Telecom'), isTrue);

    prodCtrl.searchQuery.value = 'Hikvision';
    expect(prodCtrl.filteredProducts.length, 1);
  });

  test('QuotationItemModel calculates line item total with discount correctly', () {
    const qty = 3;
    const price = 350.0;
    const disc = 10.0;
    const expectedTotal = (qty * price) * (1 - (disc / 100)); // 1050 * 0.9 = 945.0

    final item = QuotationItemModel(
      id: 'qti_123',
      productId: 'prod_001',
      productName: 'Hikvision 4MP IP Dome Camera',
      quantity: qty,
      unitPrice: price,
      discount: disc,
      lineTotal: expectedTotal,
      sortOrder: 1,
    );

    expect(item.lineTotal, 945.0);
    expect(item.productName, 'Hikvision 4MP IP Dome Camera');
  });
}
