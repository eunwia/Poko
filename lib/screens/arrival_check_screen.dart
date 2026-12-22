import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../main.dart';
import '../models/order.dart';
import '../services/database_service.dart';
import '../services/image_storage_service.dart';
import '../widgets/status_badges.dart';

class ArrivalCheckScreen extends StatefulWidget {
  const ArrivalCheckScreen({super.key, required this.order});

  final OrderRecord order;

  @override
  State<ArrivalCheckScreen> createState() => _ArrivalCheckScreenState();
}

class _ArrivalCheckScreenState extends State<ArrivalCheckScreen> {
  late List<OrderItem> _items;
  late List<String> _proofPhotoPaths;
  late TextEditingController _refundNoteController;
  bool _isSaving = false;

  static const _checkChoices = [
    ItemCheckStatus.complete,
    ItemCheckStatus.missing,
    ItemCheckStatus.wrong,
    ItemCheckStatus.damaged,
  ];

  @override
  void initState() {
    super.initState();
    _items = List<OrderItem>.from(widget.order.items);
    _proofPhotoPaths = List<String>.from(widget.order.proofPhotoPaths);
    _refundNoteController =
        TextEditingController(text: widget.order.refundNote);
  }

  @override
  void dispose() {
    _refundNoteController.dispose();
    super.dispose();
  }

  OrderStatus _computeStatus() {
    if (_items.any(
      (i) =>
          i.checkStatus == ItemCheckStatus.missing ||
          i.checkStatus == ItemCheckStatus.wrong ||
          i.checkStatus == ItemCheckStatus.damaged,
    )) {
      return OrderStatus.hasProblem;
    }
    if (_items.isNotEmpty &&
        _items.every((i) => i.checkStatus == ItemCheckStatus.complete)) {
      return OrderStatus.complete;
    }
    return OrderStatus.arrivedNotChecked;
  }

  Future<void> _addPhotosFromGallery() async {
    final paths =
        await ImageStorageService.instance.pickMultipleAndSaveImages();
    if (paths.isEmpty || !mounted) return;
    setState(() {
      _proofPhotoPaths.addAll(paths);
    });
  }

  Future<void> _takeProofPhoto() async {
    final path =
        await ImageStorageService.instance.pickAndSaveImage(ImageSource.camera);
    if (path == null || !mounted) return;
    setState(() {
      _proofPhotoPaths.add(path);
    });
  }

  Future<void> _saveCheck() async {
    final orderId = widget.order.id;
    if (orderId == null) return;
    setState(() => _isSaving = true);

    final newStatus = _computeStatus();
    await DatabaseService.instance.saveArrivalCheck(
      orderId: orderId,
      items: _items,
      proofPhotoPaths: _proofPhotoPaths,
      refundNote: _refundNoteController.text.trim(),
      newStatus: newStatus,
    );

    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final suggestedStatus = _computeStatus();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Arrival Check'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              const Text('Resulting Status: '),
              const SizedBox(width: 6),
              BadgeChip(
                label: suggestedStatus.label,
                color: statusColor(suggestedStatus),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Check Each Item',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < _items.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SoftCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_items[i].name} (Qty: ${_items[i].quantity})',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: PokoColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final choice in _checkChoices)
                          ChoiceChip(
                            label: Text(choice.label),
                            selected: _items[i].checkStatus == choice,
                            selectedColor:
                                itemCheckColor(choice).withValues(alpha: 0.2),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            onSelected: (selected) {
                              setState(() {
                                _items[i] = _items[i].copyWith(
                                  checkStatus: selected
                                      ? choice
                                      : ItemCheckStatus.unchecked,
                                );
                              });
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          Text(
            'Proof Photos',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _addPhotosFromGallery,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Gallery'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _takeProofPhoto,
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Camera'),
                ),
              ),
            ],
          ),
          if (_proofPhotoPaths.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 110,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _proofPhotoPaths.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final path = _proofPhotoPaths[index];
                  final file = File(path);
                  return Stack(
                    children: [
                      GestureDetector(
                        onTap: () => showFullScreenImage(
                          context,
                          path,
                          title: 'Proof Photo ${index + 1}',
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: file.existsSync()
                              ? Image.file(
                                  file,
                                  width: 110,
                                  height: 110,
                                  fit: BoxFit.cover,
                                )
                              : Container(
                                  width: 110,
                                  height: 110,
                                  color: Colors.grey.shade200,
                                  child: const Icon(Icons.broken_image),
                                ),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _proofPhotoPaths.removeAt(index);
                            });
                          },
                          child: Container(
                            decoration: const BoxDecoration(
                              color: Colors.black54,
                              shape: BoxShape.circle,
                            ),
                            padding: const EdgeInsets.all(4),
                            child: const Icon(
                              Icons.close,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 16),
          TextField(
            controller: _refundNoteController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Refund / Problem Note',
              hintText: 'Describe missing, wrong, or damaged items...',
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _isSaving ? null : _saveCheck,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(_isSaving ? 'Saving...' : 'Save Arrival Check'),
            ),
          ),
        ],
      ),
    );
  }
}
