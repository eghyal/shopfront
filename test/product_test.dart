import 'package:flutter_test/flutter_test.dart';
import 'package:shop/features/catalog/product.dart';
import 'package:shop/features/orders/orders_page.dart';

void main() {
  Product product([Map<String, dynamic> overrides = const {}]) => Product({
    'id': 'sku-1',
    'name': 'Paving',
    'uom': 'm²',
    'moq': 10,
    'unit_price': 105000,
    'available_qty': 12,
    ...overrides,
  });

  test('MOQ is a lower bound and quantities remain whole', () {
    expect(product().purchase(9), PurchaseState.belowMinimum);
    expect(product().purchase(10), PurchaseState.ready);
    expect(product().purchase(11), PurchaseState.ready);
    expect(product().purchase(12), PurchaseState.ready);
    expect(product().purchase(13), PurchaseState.aboveStock);
    expect(Product.quantity('10,5'), isNull);
    expect(Product.quantity('10.5'), isNull);
    expect(Product.quantity('10e1'), isNull);
  });

  test('publication and availability are checked before cart eligibility', () {
    expect(
      product({'is_published': false, 'unit_price': 0}).purchase(10),
      PurchaseState.unavailable,
    );
    expect(
      product({'available_qty': null, 'physical_qty': 100}).purchase(10),
      PurchaseState.unverified,
    );
    expect(
      product({'fulfillment_type': 'MAKE_TO_ORDER'}).purchase(10),
      PurchaseState.quote,
    );
    expect(product({'available_qty': 8}).purchase(10), PurchaseState.quote);
    expect(
      product({'unit_price': null}).purchase(10),
      PurchaseState.unverified,
    );
    expect(product({'unit_price': 0}).purchase(10), PurchaseState.quote);
  });

  test('ERP uses any positive published promo price', () {
    expect(product({'promo_price': 95000}).price, 95000);
    expect(product({'promo_price': 0}).price, 105000);
    expect(product({'promo_price': 115000}).price, 115000);
  });

  test('terminal orders and proof review never expose payment action', () {
    expect(
      const ShopOrder({
        'status': 'CANCELLED',
        'payment_status': 'AWAITING_VERIFICATION',
        'payment_method': 'TRANSFER',
      }).label,
      'Dibatalkan',
    );
    expect(
      const ShopOrder({
        'status': 'PENDING_PAYMENT',
        'payment_status': 'AWAITING_VERIFICATION',
        'payment_method': 'TRANSFER',
      }).payable,
      false,
    );
    expect(
      const ShopOrder({
        'status': 'PENDING_PAYMENT',
        'payment_method': 'TRANSFER',
      }).payable,
      true,
    );
    expect(
      const ShopOrder({'status': 'READY_TO_SHIP', 'delivery_method': 'PICKUP'})
          .label,
      'Siap diambil',
    );
  });
}
