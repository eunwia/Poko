import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../models/order.dart';

Color statusColor(OrderStatus status) {
  switch (status) {
    case OrderStatus.onTheWay:
      return const Color(0xFF2D8CFF);
    case OrderStatus.atChinaWarehouse:
      return const Color(0xFF6C63FF);
    case OrderStatus.arrivedNotChecked:
      return PokoColors.coralAccent;
    case OrderStatus.hasProblem:
      return const Color(0xFFE5484D);
    case OrderStatus.complete:
      return PokoColors.mintPrimary;
  }
}

Color platformColor(OrderPlatform platform) {
  switch (platform) {
    case OrderPlatform.pinduoduo:
      return PokoColors.coralAccent;
    case OrderPlatform.shopee:
      return const Color(0xFFEE4D2D);
    case OrderPlatform.tiktokShop:
      return PokoColors.textPrimary;
  }
}

Color itemCheckColor(ItemCheckStatus status) {
  switch (status) {
    case ItemCheckStatus.unchecked:
      return PokoColors.textSecondary;
    case ItemCheckStatus.complete:
      return PokoColors.mintPrimary;
    case ItemCheckStatus.missing:
      return const Color(0xFFE5484D);
    case ItemCheckStatus.wrong:
      return PokoColors.coralAccent;
    case ItemCheckStatus.damaged:
      return const Color(0xFF8E4EC6);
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.borderRadius = 20,
    this.color = PokoColors.surface,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.045),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(borderRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
    return box;
  }
}

class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.backgroundColor = PokoColors.surface,
    this.iconColor = PokoColors.textPrimary,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final Color backgroundColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final button = Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Icon(icon, size: 20, color: iconColor),
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: button);
    }
    return button;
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
