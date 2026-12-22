import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../models/order.dart';
import '../services/database_service.dart';
import '../widgets/status_badges.dart';
import '../widgets/tracking_webview.dart';
import 'add_order_screen.dart';
import 'arrival_check_screen.dart';

class OrderDetailsScreen extends StatefulWidget {
  const OrderDetailsScreen({super.key, required this.orderId});

  final int orderId;

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  OrderRecord? _order;
  bool _isLoading = true;
  String? _errorMessage;
  bool _trackForwarder = false;

  @override
  void initState() {
    super.initState();
    _loadOrder();
  }

  Future<void> _loadOrder() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final order =
          await DatabaseService.instance.getOrderById(widget.orderId);
      if (!mounted) return;
      setState(() {
        _order = order;
        _isLoading = false;
        if (order?.forwarderTrackingNumber == null ||
            order!.forwarderTrackingNumber!.isEmpty) {
          _trackForwarder = false;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _copyTracking(String label, String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Copied $label: $value')),
    );
  }

  Future<void> _updateStatus(OrderStatus newStatus) async {
    final order = _order;
    if (order == null || order.id == null) return;
    await DatabaseService.instance.updateOrderStatus(order.id!, newStatus);
    await _loadOrder();
  }

  Future<void> _openEditOrder() async {
    final order = _order;
    if (order == null) return;
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddOrderScreen(existingOrder: order),
      ),
    );
    if (updated == true) {
      await _loadOrder();
    }
  }

  Future<void> _openArrivalCheck() async {
    final order = _order;
    if (order == null) return;
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ArrivalCheckScreen(order: order),
      ),
    );
    if (updated == true) {
      await _loadOrder();
    }
  }

  Future<void> _confirmDelete() async {
    final order = _order;
    if (order == null || order.id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Order'),
        content: const Text(
          'Delete this order and its saved photos? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await DatabaseService.instance.deleteOrder(order.id!);
      if (!mounted) return;
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Order Details')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Order Details')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SoftCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Failed to load order:\n$_errorMessage',
                      textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _loadOrder,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final order = _order;
    if (order == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Order Details')),
        body: const Center(child: Text('Order not found.')),
      );
    }

    final hasForwarder = order.forwarderTrackingNumber != null &&
        order.forwarderTrackingNumber!.isNotEmpty;
    final activeTrackingNumber = _trackForwarder && hasForwarder
        ? order.forwarderTrackingNumber!
        : order.chinaTrackingNumber;

    final screenshotFile =
        order.screenshotPath != null ? File(order.screenshotPath!) : null;
    final hasScreenshot =
        screenshotFile != null && screenshotFile.existsSync();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      GestureDetector(
                        onTap: hasScreenshot
                            ? () => showFullScreenImage(
                                  context,
                                  order.screenshotPath!,
                                  title: 'Order Screenshot',
                                )
                            : null,
                        child: Container(
                          height: 200,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            gradient: hasScreenshot
                                ? null
                                : const LinearGradient(
                                    colors: [
                                      Color(0xFFC8F3E1),
                                      Color(0xFFE7FAF2),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                          ),
                          child: hasScreenshot
                              ? Image.file(screenshotFile, fit: BoxFit.cover)
                              : const Center(
                                  child: Icon(
                                    Icons.inventory_2_rounded,
                                    size: 64,
                                    color: PokoColors.mintPrimary,
                                  ),
                                ),
                        ),
                      ),
                      Positioned(
                        top: 12,
                        left: 16,
                        right: 16,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            CircleIconButton(
                              icon: Icons.arrow_back_ios_new_rounded,
                              tooltip: 'Back',
                              onTap: () => Navigator.of(context).pop(),
                            ),
                            Row(
                              children: [
                                CircleIconButton(
                                  icon: Icons.edit_outlined,
                                  tooltip: 'Edit Order',
                                  onTap: _openEditOrder,
                                ),
                                const SizedBox(width: 8),
                                CircleIconButton(
                                  icon: Icons.delete_outline,
                                  tooltip: 'Delete Order',
                                  iconColor: Colors.redAccent,
                                  onTap: _confirmDelete,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Transform.translate(
                    offset: const Offset(0, -24),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: SoftCard(
                        borderRadius: 22,
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      BadgeChip(
                                        label: order.platform.label,
                                        color: platformColor(order.platform),
                                      ),
                                      BadgeChip(
                                        label: order.status.label,
                                        color: statusColor(order.status),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    order.chinaTrackingNumber,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: PokoColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Ordered ${formatDateYmd(order.orderDate)}  •  ${order.items.length} item(s)',
                                    style: const TextStyle(
                                      color: PokoColors.textSecondary,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: PokoColors.coralAccent,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                order.price.toStringAsFixed(2),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SoftCard(
                          child: Column(
                            children: [
                              DropdownButtonFormField<OrderStatus>(
                                initialValue: order.status,
                                decoration: const InputDecoration(
                                  labelText: 'Order Status (Manual Update)',
                                ),
                                items: OrderStatus.values
                                    .map(
                                      (s) => DropdownMenuItem(
                                        value: s,
                                        child: Text(s.label),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (value) {
                                  if (value != null && value != order.status) {
                                    _updateStatus(value);
                                  }
                                },
                              ),
                              const SizedBox(height: 12),
                              _TrackingRow(
                                label: 'China Tracking',
                                value: order.chinaTrackingNumber,
                                onCopy: () => _copyTracking(
                                  'China tracking',
                                  order.chinaTrackingNumber,
                                ),
                              ),
                              if (hasForwarder) ...[
                                const Divider(height: 16),
                                _TrackingRow(
                                  label: 'Forwarder Tracking',
                                  value: order.forwarderTrackingNumber!,
                                  onCopy: () => _copyTracking(
                                    'Forwarder tracking',
                                    order.forwarderTrackingNumber!,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Tracking Result (17TRACK)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: PokoColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (hasForwarder)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: SegmentedButton<bool>(
                              segments: const [
                                ButtonSegment(
                                  value: false,
                                  label: Text('China Tracking'),
                                ),
                                ButtonSegment(
                                  value: true,
                                  label: Text('Forwarder'),
                                ),
                              ],
                              selected: {_trackForwarder},
                              onSelectionChanged: (selection) {
                                setState(
                                    () => _trackForwarder = selection.first);
                              },
                            ),
                          ),
                        SoftCard(
                          padding: EdgeInsets.zero,
                          borderRadius: 20,
                          child: TrackingWebView(
                            trackingNumber: activeTrackingNumber,
                            height: 540,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Ordered Items (${order.items.length})',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: PokoColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SoftCard(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                            children: [
                              for (var i = 0; i < order.items.length; i++) ...[
                                if (i > 0) const Divider(height: 1),
                                ListTile(
                                  title: Text(
                                    order.items[i].name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle:
                                      Text('Qty: ${order.items[i].quantity}'),
                                  trailing: BadgeChip(
                                    label: order.items[i].checkStatus.label,
                                    color: itemCheckColor(
                                        order.items[i].checkStatus),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (order.refundNote.isNotEmpty ||
                            order.proofPhotoPaths.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          const Text(
                            'Arrival Check Notes & Proof',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: PokoColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (order.refundNote.isNotEmpty)
                            SoftCard(
                              child: SizedBox(
                                width: double.infinity,
                                child: Text(order.refundNote),
                              ),
                            ),
                          if (order.proofPhotoPaths.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            SizedBox(
                              height: 100,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: order.proofPhotoPaths.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 10),
                                itemBuilder: (context, index) {
                                  final path = order.proofPhotoPaths[index];
                                  final file = File(path);
                                  if (!file.existsSync()) {
                                    return const SizedBox.shrink();
                                  }
                                  return GestureDetector(
                                    onTap: () => showFullScreenImage(
                                      context,
                                      path,
                                      title: 'Proof Photo ${index + 1}',
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(14),
                                      child: Image.file(
                                        file,
                                        width: 100,
                                        height: 100,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ],
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              decoration: BoxDecoration(
                color: PokoColors.surface,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 12,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: PokoColors.mintSoft,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: IconButton(
                      icon: const Icon(
                        Icons.copy_rounded,
                        color: PokoColors.mintPrimary,
                      ),
                      tooltip: 'Copy Active Tracking',
                      onPressed: () => _copyTracking(
                        _trackForwarder && hasForwarder
                            ? 'Forwarder tracking'
                            : 'China tracking',
                        activeTrackingNumber,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _openArrivalCheck,
                      icon: const Icon(Icons.fact_check_outlined),
                      label: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        child: Text('Arrival Check'),
                      ),
                    ),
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

class _TrackingRow extends StatelessWidget {
  const _TrackingRow({
    required this.label,
    required this.value,
    required this.onCopy,
  });

  final String label;
  final String value;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: PokoColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 2),
              SelectableText(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: PokoColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          icon: const Icon(
            Icons.copy_rounded,
            size: 20,
            color: PokoColors.mintPrimary,
          ),
          tooltip: 'Copy $label',
          onPressed: onCopy,
        ),
      ],
    );
  }
}
