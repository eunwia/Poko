import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../models/order.dart';
import '../services/database_service.dart';
import '../widgets/status_badges.dart';
import 'add_order_screen.dart';
import 'order_details_screen.dart';

class OrderListScreen extends StatefulWidget {
  const OrderListScreen({super.key});

  @override
  State<OrderListScreen> createState() => _OrderListScreenState();
}

class _OrderListScreenState extends State<OrderListScreen> {
  final TextEditingController _searchController = TextEditingController();
  OrderStatus? _selectedStatus;
  List<OrderRecord> _orders = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final orders = await DatabaseService.instance.getOrders(
        statusFilter: _selectedStatus,
        searchQuery: _searchController.text,
      );
      if (!mounted) return;
      setState(() {
        _orders = orders;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _openAddOrder() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AddOrderScreen()),
    );
    if (saved == true) {
      await _loadOrders();
    }
  }

  Future<void> _openOrderDetails(OrderRecord order) async {
    if (order.id == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => OrderDetailsScreen(orderId: order.id!),
      ),
    );
    await _loadOrders();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final needCheckCount = _orders
        .where((o) =>
            o.status == OrderStatus.arrivedNotChecked ||
            o.status == OrderStatus.hasProblem)
        .length;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: PokoColors.mintSoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.inventory_2_rounded,
                      color: PokoColors.mintPrimary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Track & verify',
                          style: TextStyle(
                            color: PokoColors.textSecondary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          'Poko Orders',
                          style: TextStyle(
                            color: PokoColors.textPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  CircleIconButton(
                    icon: Icons.add,
                    tooltip: 'Add Order',
                    onTap: _openAddOrder,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: PokoColors.mintSoft,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: SoftCard(
                  borderRadius: 18,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  onTap: _openAddOrder,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _orders.isEmpty
                                  ? 'Start Tracking Orders'
                                  : '${_orders.length} Orders Shown',
                              style: const TextStyle(
                                color: PokoColors.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              needCheckCount > 0
                                  ? '$needCheckCount need arrival check or attention'
                                  : 'Tap + to add Pinduoduo, Shopee or TikTok',
                              style: const TextStyle(
                                color: PokoColors.textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: PokoColors.coralAccent,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_forward_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                decoration: BoxDecoration(
                  color: PokoColors.surface,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => _loadOrders(),
                  decoration: InputDecoration(
                    hintText: 'Search by tracking number...',
                    hintStyle: const TextStyle(color: PokoColors.textSecondary),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: PokoColors.textSecondary,
                    ),
                    filled: true,
                    fillColor: PokoColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(28),
                      borderSide: const BorderSide(
                        color: PokoColors.mintPrimary,
                        width: 1.5,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchController.clear();
                              _loadOrders();
                            },
                          )
                        : null,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _StatusPill(
                    label: 'All',
                    selected: _selectedStatus == null,
                    onTap: () {
                      setState(() => _selectedStatus = null);
                      _loadOrders();
                    },
                  ),
                  for (final status in OrderStatus.values)
                    _StatusPill(
                      label: status.label,
                      selected: _selectedStatus == status,
                      onTap: () {
                        setState(() {
                          _selectedStatus =
                              _selectedStatus == status ? null : status;
                        });
                        _loadOrders();
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _errorMessage != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: SoftCard(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    size: 44,
                                    color: Colors.redAccent,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    'Could not load orders:\n$_errorMessage',
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 12),
                                  FilledButton(
                                    onPressed: _loadOrders,
                                    child: const Text('Retry'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : _orders.isEmpty
                          ? _EmptyOrdersView(
                              hasFilters: _selectedStatus != null ||
                                  _searchController.text.trim().isNotEmpty,
                              onClearFilters: () {
                                _searchController.clear();
                                setState(() => _selectedStatus = null);
                                _loadOrders();
                              },
                            )
                          : RefreshIndicator(
                              onRefresh: _loadOrders,
                              child: ListView.separated(
                                padding:
                                    const EdgeInsets.fromLTRB(20, 4, 20, 92),
                                itemCount: _orders.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final order = _orders[index];
                                  return _OrderCard(
                                    order: order,
                                    onTap: () => _openOrderDetails(order),
                                  );
                                },
                              ),
                            ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddOrder,
        backgroundColor: PokoColors.mintPrimary,
        foregroundColor: Colors.white,
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add Order',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Material(
        color: selected ? PokoColors.mintPrimary : PokoColors.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : PokoColors.textSecondary,
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.order,
    required this.onTap,
  });

  final OrderRecord order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final screenshotFile =
        order.screenshotPath != null ? File(order.screenshotPath!) : null;
    final hasScreenshot =
        screenshotFile != null && screenshotFile.existsSync();
    final totalQty =
        order.items.fold<int>(0, (sum, item) => sum + item.quantity);

    return SoftCard(
      padding: const EdgeInsets.all(12),
      borderRadius: 20,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: 72,
              height: 72,
              color: PokoColors.mintLight,
              child: hasScreenshot
                  ? Image.file(screenshotFile, fit: BoxFit.cover)
                  : const Icon(
                      Icons.local_shipping_outlined,
                      color: PokoColors.mintPrimary,
                      size: 30,
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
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
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: PokoColors.coralAccent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        order.price.toStringAsFixed(2),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  order.chinaTrackingNumber,
                  style: const TextStyle(
                    color: PokoColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (order.forwarderTrackingNumber != null &&
                    order.forwarderTrackingNumber!.isNotEmpty)
                  Text(
                    'FWD: ${order.forwarderTrackingNumber}',
                    style: const TextStyle(
                      color: PokoColors.textSecondary,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                const SizedBox(height: 4),
                Text(
                  '${formatDateYmd(order.orderDate)}  •  ${order.items.length} item(s) ($totalQty qty)',
                  style: const TextStyle(
                    color: PokoColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyOrdersView extends StatelessWidget {
  const _EmptyOrdersView({
    required this.hasFilters,
    required this.onClearFilters,
  });

  final bool hasFilters;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: SoftCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: PokoColors.mintSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.local_shipping_outlined,
                  size: 32,
                  color: PokoColors.mintPrimary,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                hasFilters
                    ? 'No orders match your filter or search.'
                    : 'No orders yet',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: PokoColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                hasFilters
                    ? 'Try clearing the filter or searching another tracking number.'
                    : 'Tap "Add Order" below to track your Pinduoduo, Shopee, or TikTok Shop orders.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: PokoColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              if (hasFilters) ...[
                const SizedBox(height: 14),
                OutlinedButton(
                  onPressed: onClearFilters,
                  child: const Text('Clear Filters'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
