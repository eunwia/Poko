import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../models/order.dart';

Color statusColor(OrderStatus status) {
  switch (status) {
    case OrderStatus.onTheWay:
      return Colors.blue;
    case OrderStatus.atChinaWarehouse:
      return Colors.indigo;
    case OrderStatus.arrivedNotChecked:
      return Colors.orange;
    case OrderStatus.hasProblem:
      return Colors.red;
    case OrderStatus.complete:
      return Colors.green;
  }
}

Color platformColor(OrderPlatform platform) {
  switch (platform) {
    case OrderPlatform.pinduoduo:
      return Colors.deepOrange;
    case OrderPlatform.shopee:
      return Colors.orange;
    case OrderPlatform.tiktokShop:
      return Colors.black87;
  }
}

Color itemCheckColor(ItemCheckStatus status) {
  switch (status) {
    case ItemCheckStatus.unchecked:
      return Colors.grey;
    case ItemCheckStatus.complete:
      return Colors.green;
    case ItemCheckStatus.missing:
      return Colors.red;
    case ItemCheckStatus.wrong:
      return Colors.deepOrange;
    case ItemCheckStatus.damaged:
      return Colors.purple;
  }
}

class BadgeChip extends StatelessWidget {
  const BadgeChip({
    super.key,
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

void showFullScreenImage(BuildContext context, String filePath, {String? title}) {
  final file = File(filePath);
  if (!file.existsSync()) return;

  showDialog<void>(
    context: context,
    builder: (context) {
      return Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            title: Text(title ?? 'Photo'),
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          backgroundColor: Colors.black,
          body: Center(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: Image.file(file),
            ),
          ),
        ),
      );
    },
  );
}
