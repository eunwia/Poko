import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Failed to load order:\n$_errorMessage',
                    textAlign: TextAlign.center),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _loadOrder,
                  child: const Text('Retry'),
                ),
              ],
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
      appBar: AppBar(
        title: Text('${order.platform.label} Order'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit Order',
            onPressed: _openEditOrder,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete Order',
            onPressed: _confirmDelete,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      BadgeChip(
                        label: order.platform.label,
                        color: platformColor(order.platform),
                      ),
                      Text(
                        '${formatDateYmd(order.orderDate)}  •  ${order.price.toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<OrderStatus>(
                    initialValue: order.status,
                    decoration: const InputDecoration(
                      labelText: 'Order Status (Manual Update)',
                      isDense: true,
                      border: OutlineInputBorder(),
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
                    const SizedBox(height: 6),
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
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _openArrivalCheck,
            icon: const Icon(Icons.fact_check_outlined),
            label: const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('Arrival Check'),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Tracking Result (17TRACK)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (hasForwarder)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('China Tracking')),
                  ButtonSegment(value: true, label: Text('Forwarder')),
                ],
                selected: {_trackForwarder},
                onSelectionChanged: (selection) {
                  setState(() => _trackForwarder = selection.first);
                },
              ),
            ),
          Card(
            clipBehavior: Clip.antiAlias,
            child: TrackingWebView(
              trackingNumber: activeTrackingNumber,
              height: 540,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Ordered Items (${order.items.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < order.items.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  ListTile(
                    title: Text(order.items[i].name),
                    subtitle: Text('Qty: ${order.items[i].quantity}'),
                    trailing: BadgeChip(
                      label: order.items[i].checkStatus.label,
                      color: itemCheckColor(order.items[i].checkStatus),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (hasScreenshot) ...[
            const SizedBox(height: 16),
            Text(
              'Order Screenshot',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => showFullScreenImage(
                context,
                order.screenshotPath!,
                title: 'Order Screenshot',
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.file(
                  screenshotFile,
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ],
          if (order.refundNote.isNotEmpty ||
              order.proofPhotoPaths.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Arrival Check Notes & Proof',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (order.refundNote.isNotEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(order.refundNote),
                ),
              ),
            if (order.proofPhotoPaths.isNotEmpty) ...[
              const SizedBox(height: 8),
              SizedBox(
                height: 100,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: order.proofPhotoPaths.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final path = order.proofPhotoPaths[index];
                    final file = File(path);
                    if (!file.existsSync()) return const SizedBox.shrink();
                    return GestureDetector(
                      onTap: () => showFullScreenImage(
                        context,
                        path,
                        title: 'Proof Photo ${index + 1}',
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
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
                style: Theme.of(context).textTheme.labelSmall,
              ),
              SelectableText(
                value,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        IconButton(
          icon: const Icon(Icons.copy, size: 20),
          tooltip: 'Copy $label',
          onPressed: onCopy,
        ),
      ],
    );
  }
}
