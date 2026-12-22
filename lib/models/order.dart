enum OrderPlatform {
  pinduoduo('pinduoduo', 'Pinduoduo'),
  shopee('shopee', 'Shopee'),
  tiktokShop('tiktok_shop', 'TikTok Shop');

  const OrderPlatform(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static OrderPlatform fromDb(String value) {
    return OrderPlatform.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => OrderPlatform.pinduoduo,
    );
  }
}

enum OrderStatus {
  onTheWay('on_the_way', 'On the way'),
  atChinaWarehouse('at_china_warehouse', 'At China warehouse'),
  arrivedNotChecked('arrived_not_checked', 'Arrived but not checked'),
  hasProblem('has_problem', 'Has a problem'),
  complete('complete', 'Complete');

  const OrderStatus(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static OrderStatus fromDb(String value) {
    return OrderStatus.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => OrderStatus.onTheWay,
    );
  }
}

enum ItemCheckStatus {
  unchecked('unchecked', 'Unchecked'),
  complete('complete', 'Complete'),
  missing('missing', 'Missing'),
  wrong('wrong', 'Wrong'),
  damaged('damaged', 'Damaged');

  const ItemCheckStatus(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static ItemCheckStatus fromDb(String value) {
    return ItemCheckStatus.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => ItemCheckStatus.unchecked,
    );
  }
}

class OrderItem {
  const OrderItem({
    this.id,
    this.orderId,
    required this.name,
    required this.quantity,
    this.checkStatus = ItemCheckStatus.unchecked,
  });

  final int? id;
  final int? orderId;
  final String name;
  final int quantity;
  final ItemCheckStatus checkStatus;

  OrderItem copyWith({
    int? id,
    int? orderId,
    String? name,
    int? quantity,
    ItemCheckStatus? checkStatus,
  }) {
    return OrderItem(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      checkStatus: checkStatus ?? this.checkStatus,
    );
  }

  Map<String, dynamic> toMap(int parentOrderId) {
    return {
      if (id != null) 'id': id,
      'order_id': parentOrderId,
      'name': name,
      'quantity': quantity,
      'check_status': checkStatus.dbValue,
    };
  }

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      id: map['id'] as int?,
      orderId: map['order_id'] as int?,
      name: map['name'] as String,
      quantity: map['quantity'] as int,
      checkStatus: ItemCheckStatus.fromDb(map['check_status'] as String),
    );
  }
}

class OrderRecord {
  const OrderRecord({
    this.id,
    required this.platform,
    required this.orderDate,
    required this.price,
    required this.chinaTrackingNumber,
    this.forwarderTrackingNumber,
    this.screenshotPath,
    this.status = OrderStatus.onTheWay,
    this.refundNote = '',
    this.items = const [],
    this.proofPhotoPaths = const [],
    this.createdAt,
  });

  final int? id;
  final OrderPlatform platform;
  final DateTime orderDate;
  final double price;
  final String chinaTrackingNumber;
  final String? forwarderTrackingNumber;
  final String? screenshotPath;
  final OrderStatus status;
  final String refundNote;
  final List<OrderItem> items;
  final List<String> proofPhotoPaths;
  final DateTime? createdAt;

  OrderRecord copyWith({
    int? id,
    OrderPlatform? platform,
    DateTime? orderDate,
    double? price,
    String? chinaTrackingNumber,
    String? forwarderTrackingNumber,
    bool clearForwarderTracking = false,
    String? screenshotPath,
    bool clearScreenshot = false,
    OrderStatus? status,
    String? refundNote,
    List<OrderItem>? items,
    List<String>? proofPhotoPaths,
    DateTime? createdAt,
  }) {
    return OrderRecord(
      id: id ?? this.id,
      platform: platform ?? this.platform,
      orderDate: orderDate ?? this.orderDate,
      price: price ?? this.price,
      chinaTrackingNumber: chinaTrackingNumber ?? this.chinaTrackingNumber,
      forwarderTrackingNumber: clearForwarderTracking
          ? null
          : (forwarderTrackingNumber ?? this.forwarderTrackingNumber),
      screenshotPath:
          clearScreenshot ? null : (screenshotPath ?? this.screenshotPath),
      status: status ?? this.status,
      refundNote: refundNote ?? this.refundNote,
      items: items ?? this.items,
      proofPhotoPaths: proofPhotoPaths ?? this.proofPhotoPaths,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'platform': platform.dbValue,
      'order_date': orderDate.toIso8601String(),
      'price': price,
      'china_tracking_number': chinaTrackingNumber,
      'forwarder_tracking_number': forwarderTrackingNumber,
      'screenshot_path': screenshotPath,
      'status': status.dbValue,
      'refund_note': refundNote,
      'created_at': (createdAt ?? DateTime.now()).toIso8601String(),
    };
  }

  factory OrderRecord.fromMap(
    Map<String, dynamic> map, {
    List<OrderItem> items = const [],
    List<String> proofPhotoPaths = const [],
  }) {
    return OrderRecord(
      id: map['id'] as int?,
      platform: OrderPlatform.fromDb(map['platform'] as String),
      orderDate: DateTime.parse(map['order_date'] as String),
      price: (map['price'] as num).toDouble(),
      chinaTrackingNumber: map['china_tracking_number'] as String,
      forwarderTrackingNumber: map['forwarder_tracking_number'] as String?,
      screenshotPath: map['screenshot_path'] as String?,
      status: OrderStatus.fromDb(map['status'] as String),
      refundNote: (map['refund_note'] as String?) ?? '',
      items: items,
      proofPhotoPaths: proofPhotoPaths,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'] as String)
          : null,
    );
  }
}

String formatDateYmd(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}
