import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../models/order.dart';
import '../services/database_service.dart';
import '../services/image_storage_service.dart';
import '../widgets/status_badges.dart';

class AddOrderScreen extends StatefulWidget {
  const AddOrderScreen({super.key, this.existingOrder});

  final OrderRecord? existingOrder;

  @override
  State<AddOrderScreen> createState() => _AddOrderScreenState();
}

class _AddOrderScreenState extends State<AddOrderScreen> {
  final _formKey = GlobalKey<FormState>();
  final _priceController = TextEditingController();
  final _chinaTrackingController = TextEditingController();
  final _forwarderTrackingController = TextEditingController();

  late OrderPlatform _platform;
  late DateTime _orderDate;
  String? _screenshotPath;
  final List<_ItemFormRow> _itemRows = [];
  bool _isSaving = false;

  bool get _isEditing => widget.existingOrder != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingOrder;
    if (existing != null) {
      _platform = existing.platform;
      _orderDate = existing.orderDate;
      _priceController.text = existing.price.toStringAsFixed(2);
      _chinaTrackingController.text = existing.chinaTrackingNumber;
      _forwarderTrackingController.text =
          existing.forwarderTrackingNumber ?? '';
      _screenshotPath = existing.screenshotPath;
      for (final item in existing.items) {
        _itemRows.add(
          _ItemFormRow(
            id: item.id,
            name: item.name,
            quantity: item.quantity,
            checkStatus: item.checkStatus,
          ),
        );
      }
    } else {
      _platform = OrderPlatform.pinduoduo;
      _orderDate = DateTime.now();
    }

    if (_itemRows.isEmpty) {
      _itemRows.add(_ItemFormRow());
    }
  }

  @override
  void dispose() {
    _priceController.dispose();
    _chinaTrackingController.dispose();
    _forwarderTrackingController.dispose();
    for (final row in _itemRows) {
      row.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _orderDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _orderDate = picked);
    }
  }

  Future<void> _pickScreenshot(ImageSource source) async {
    final savedPath =
        await ImageStorageService.instance.pickAndSaveImage(source);
    if (savedPath == null || !mounted) return;
    setState(() {
      _screenshotPath = savedPath;
    });
  }

  void _addItemRow() {
    setState(() {
      _itemRows.add(_ItemFormRow());
    });
  }

  void _removeItemRow(int index) {
    if (_itemRows.length <= 1) return;
    setState(() {
      final removed = _itemRows.removeAt(index);
      removed.dispose();
    });
  }

  Future<void> _saveOrder() async {
    if (!_formKey.currentState!.validate()) return;

    final items = <OrderItem>[];
    for (final row in _itemRows) {
      final name = row.nameController.text.trim();
      final qty = int.tryParse(row.qtyController.text.trim()) ?? 0;
      if (name.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a name for every item.')),
        );
        return;
      }
      if (qty <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Item quantity must be at least 1.')),
        );
        return;
      }
      items.add(
        OrderItem(
          id: row.id,
          orderId: widget.existingOrder?.id,
          name: name,
          quantity: qty,
          checkStatus: row.checkStatus,
        ),
      );
    }

    setState(() => _isSaving = true);

    final price = double.tryParse(_priceController.text.trim()) ?? 0.0;
    final forwarder = _forwarderTrackingController.text.trim();
    final existing = widget.existingOrder;

    final record = OrderRecord(
      id: existing?.id,
      platform: _platform,
      orderDate: _orderDate,
      price: price,
      chinaTrackingNumber: _chinaTrackingController.text.trim(),
      forwarderTrackingNumber: forwarder.isEmpty ? null : forwarder,
      screenshotPath: _screenshotPath,
      status: existing?.status ?? OrderStatus.onTheWay,
      refundNote: existing?.refundNote ?? '',
      items: items,
      proofPhotoPaths: existing?.proofPhotoPaths ?? const [],
      createdAt: existing?.createdAt,
    );

    if (_isEditing) {
      await DatabaseService.instance.updateOrder(record);
    } else {
      await DatabaseService.instance.insertOrder(record);
    }

    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final hasScreenshot =
        _screenshotPath != null && File(_screenshotPath!).existsSync();

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Order' : 'Add Order'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SoftCard(
              child: Column(
                children: [
                  DropdownButtonFormField<OrderPlatform>(
                    initialValue: _platform,
                    decoration: const InputDecoration(
                      labelText: 'Platform',
                    ),
                    items: OrderPlatform.values
                        .map(
                          (p) => DropdownMenuItem(
                            value: p,
                            child: Text(p.label),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _platform = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: _pickDate,
                          child: InputDecorator(
                            decoration: const InputDecoration(
                              labelText: 'Order Date',
                              suffixIcon: Icon(Icons.calendar_today),
                            ),
                            child: Text(formatDateYmd(_orderDate)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _priceController,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Price',
                            hintText: '0.00',
                          ),
                          validator: (value) {
                            final trimmed = value?.trim() ?? '';
                            if (trimmed.isEmpty) return 'Enter price';
                            final parsed = double.tryParse(trimmed);
                            if (parsed == null || parsed < 0) {
                              return 'Invalid price';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _chinaTrackingController,
                    maxLength: 50,
                    decoration: const InputDecoration(
                      labelText: 'China Tracking Number *',
                      hintText: 'Required',
                      counterText: '',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'China tracking number is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _forwarderTrackingController,
                    maxLength: 50,
                    decoration: const InputDecoration(
                      labelText: 'Forwarder Tracking Number (Optional)',
                      counterText: '',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Order Screenshot',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: PokoColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            SoftCard(
              child: hasScreenshot
                  ? Stack(
                      children: [
                        GestureDetector(
                          onTap: () => showFullScreenImage(
                            context,
                            _screenshotPath!,
                            title: 'Order Screenshot',
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.file(
                              File(_screenshotPath!),
                              height: 180,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: CircleIconButton(
                            icon: Icons.delete_outline,
                            iconColor: Colors.redAccent,
                            onTap: () {
                              setState(() => _screenshotPath = null);
                            },
                          ),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                _pickScreenshot(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library_outlined),
                            label: const Text('Gallery'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                _pickScreenshot(ImageSource.camera),
                            icon: const Icon(Icons.camera_alt_outlined),
                            label: const Text('Camera'),
                          ),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Items',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: PokoColors.textPrimary,
                  ),
                ),
                TextButton.icon(
                  onPressed: _addItemRow,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Item'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            SoftCard(
              child: Column(
                children: [
                  for (var i = 0; i < _itemRows.length; i++)
                    Padding(
                      padding: EdgeInsets.only(
                          bottom: i == _itemRows.length - 1 ? 0 : 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: TextFormField(
                              controller: _itemRows[i].nameController,
                              decoration: InputDecoration(
                                labelText: 'Item ${i + 1}',
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 1,
                            child: TextFormField(
                              controller: _itemRows[i].qtyController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Qty',
                                isDense: true,
                              ),
                            ),
                          ),
                          if (_itemRows.length > 1)
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline),
                              onPressed: () => _removeItemRow(i),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _isSaving ? null : _saveOrder,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  _isSaving
                      ? 'Saving...'
                      : (_isEditing ? 'Save Changes' : 'Save Order'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ItemFormRow {
  _ItemFormRow({
    this.id,
    String name = '',
    int quantity = 1,
    this.checkStatus = ItemCheckStatus.unchecked,
  })  : nameController = TextEditingController(text: name),
        qtyController = TextEditingController(text: quantity.toString());

  final int? id;
  final ItemCheckStatus checkStatus;
  final TextEditingController nameController;
  final TextEditingController qtyController;

  void dispose() {
    nameController.dispose();
    qtyController.dispose();
  }
}
