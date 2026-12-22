import 'package:flutter_test/flutter_test.dart';

import 'package:poko/models/order.dart';

void main() {
  test('OrderRecord and OrderItem map round-trip', () {
    final now = DateTime(2026, 12, 22);
    final item = const OrderItem(
      id: 1,
      orderId: 10,
      name: 'Phone Case',
      quantity: 2,
      checkStatus: ItemCheckStatus.complete,
    );

    final order = OrderRecord(
      id: 10,
      platform: OrderPlatform.shopee,
      orderDate: now,
      price: 25.50,
      chinaTrackingNumber: 'YT1234567890',
      forwarderTrackingNumber: 'FWD987654',
      status: OrderStatus.arrivedNotChecked,
      refundNote: 'All good',
      items: [item],
      proofPhotoPaths: const ['/tmp/proof1.jpg'],
      createdAt: now,
    );

    final map = order.toMap();
    final restored = OrderRecord.fromMap(
      map,
      items: [OrderItem.fromMap(item.toMap(10))],
      proofPhotoPaths: order.proofPhotoPaths,
    );

    expect(restored.platform, OrderPlatform.shopee);
    expect(restored.chinaTrackingNumber, 'YT1234567890');
    expect(restored.forwarderTrackingNumber, 'FWD987654');
    expect(restored.status, OrderStatus.arrivedNotChecked);
    expect(restored.items.single.name, 'Phone Case');
    expect(restored.items.single.quantity, 2);
    expect(restored.items.single.checkStatus, ItemCheckStatus.complete);
  });
}
