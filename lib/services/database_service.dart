import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/order.dart';
import 'image_storage_service.dart';

class DatabaseService {
  DatabaseService._();

  static final DatabaseService instance = DatabaseService._();
  static Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'poko.db');
    return openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE orders (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            platform TEXT NOT NULL,
            order_date TEXT NOT NULL,
            price REAL NOT NULL,
            china_tracking_number TEXT NOT NULL,
            forwarder_tracking_number TEXT,
            screenshot_path TEXT,
            status TEXT NOT NULL,
            refund_note TEXT NOT NULL DEFAULT '',
            created_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE order_items (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            order_id INTEGER NOT NULL,
            name TEXT NOT NULL,
            quantity INTEGER NOT NULL,
            check_status TEXT NOT NULL DEFAULT 'unchecked',
            FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE
          )
        ''');

        await db.execute('''
          CREATE TABLE arrival_proof_photos (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            order_id INTEGER NOT NULL,
            file_path TEXT NOT NULL,
            created_at TEXT NOT NULL,
            FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE
          )
        ''');
      },
    );
  }

  Future<List<OrderRecord>> getOrders({
    OrderStatus? statusFilter,
    String? searchQuery,
  }) async {
    final db = await database;
    final whereClauses = <String>[];
    final whereArgs = <Object?>[];

    if (statusFilter != null) {
      whereClauses.add('status = ?');
      whereArgs.add(statusFilter.dbValue);
    }

    final query = searchQuery?.trim() ?? '';
    if (query.isNotEmpty) {
      whereClauses.add(
        '(china_tracking_number LIKE ? OR forwarder_tracking_number LIKE ?)',
      );
      final pattern = '%$query%';
      whereArgs.add(pattern);
      whereArgs.add(pattern);
    }

    final rows = await db.query(
      'orders',
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'order_date DESC, id DESC',
    );

    if (rows.isEmpty) return [];

    final orderIds = rows.map((r) => r['id'] as int).toList();
    final itemsByOrder = await _fetchItemsForOrders(db, orderIds);
    final photosByOrder = await _fetchPhotosForOrders(db, orderIds);

    return rows.map((row) {
      final id = row['id'] as int;
      return OrderRecord.fromMap(
        row,
        items: itemsByOrder[id] ?? const [],
        proofPhotoPaths: photosByOrder[id] ?? const [],
      );
    }).toList();
  }

  Future<OrderRecord?> getOrderById(int id) async {
    final db = await database;
    final rows = await db.query(
      'orders',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;

    final itemsByOrder = await _fetchItemsForOrders(db, [id]);
    final photosByOrder = await _fetchPhotosForOrders(db, [id]);

    return OrderRecord.fromMap(
      rows.first,
      items: itemsByOrder[id] ?? const [],
      proofPhotoPaths: photosByOrder[id] ?? const [],
    );
  }

  Future<Map<int, List<OrderItem>>> _fetchItemsForOrders(
    Database db,
    List<int> orderIds,
  ) async {
    final placeholders = List.filled(orderIds.length, '?').join(',');
    final rows = await db.query(
      'order_items',
      where: 'order_id IN ($placeholders)',
      whereArgs: orderIds,
      orderBy: 'id ASC',
    );
    final map = <int, List<OrderItem>>{};
    for (final row in rows) {
      final item = OrderItem.fromMap(row);
      final orderId = item.orderId!;
      map.putIfAbsent(orderId, () => []).add(item);
    }
    return map;
  }

  Future<Map<int, List<String>>> _fetchPhotosForOrders(
    Database db,
    List<int> orderIds,
  ) async {
    final placeholders = List.filled(orderIds.length, '?').join(',');
    final rows = await db.query(
      'arrival_proof_photos',
      where: 'order_id IN ($placeholders)',
      whereArgs: orderIds,
      orderBy: 'id ASC',
    );
    final map = <int, List<String>>{};
    for (final row in rows) {
      final orderId = row['order_id'] as int;
      final path = row['file_path'] as String;
      map.putIfAbsent(orderId, () => []).add(path);
    }
    return map;
  }

  Future<int> insertOrder(OrderRecord order) async {
    final db = await database;
    return db.transaction((txn) async {
      final orderMap = order.toMap()..remove('id');
      final orderId = await txn.insert('orders', orderMap);

      for (final item in order.items) {
        final itemMap = item.toMap(orderId)..remove('id');
        await txn.insert('order_items', itemMap);
      }

      final now = DateTime.now().toIso8601String();
      for (final photoPath in order.proofPhotoPaths) {
        await txn.insert('arrival_proof_photos', {
          'order_id': orderId,
          'file_path': photoPath,
          'created_at': now,
        });
      }

      return orderId;
    });
  }

  Future<void> updateOrder(OrderRecord order) async {
    final orderId = order.id;
    if (orderId == null) {
      throw ArgumentError('Cannot update an order without an id.');
    }
    final db = await database;
    await db.transaction((txn) async {
      await txn.update(
        'orders',
        order.toMap()..remove('id'),
        where: 'id = ?',
        whereArgs: [orderId],
      );

      await txn.delete(
        'order_items',
        where: 'order_id = ?',
        whereArgs: [orderId],
      );

      for (final item in order.items) {
        final itemMap = item.toMap(orderId)..remove('id');
        await txn.insert('order_items', itemMap);
      }
    });
  }

  Future<void> updateOrderStatus(int orderId, OrderStatus status) async {
    final db = await database;
    await db.update(
      'orders',
      {'status': status.dbValue},
      where: 'id = ?',
      whereArgs: [orderId],
    );
  }

  Future<void> saveArrivalCheck({
    required int orderId,
    required List<OrderItem> items,
    required List<String> proofPhotoPaths,
    required String refundNote,
    required OrderStatus newStatus,
  }) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update(
        'orders',
        {
          'status': newStatus.dbValue,
          'refund_note': refundNote,
        },
        where: 'id = ?',
        whereArgs: [orderId],
      );

      for (final item in items) {
        if (item.id != null) {
          await txn.update(
            'order_items',
            {'check_status': item.checkStatus.dbValue},
            where: 'id = ? AND order_id = ?',
            whereArgs: [item.id, orderId],
          );
        }
      }

      await txn.delete(
        'arrival_proof_photos',
        where: 'order_id = ?',
        whereArgs: [orderId],
      );

      final now = DateTime.now().toIso8601String();
      for (final photoPath in proofPhotoPaths) {
        await txn.insert('arrival_proof_photos', {
          'order_id': orderId,
          'file_path': photoPath,
          'created_at': now,
        });
      }
    });
  }

  Future<void> deleteOrder(int orderId) async {
    final existing = await getOrderById(orderId);
    final db = await database;
    await db.delete(
      'orders',
      where: 'id = ?',
      whereArgs: [orderId],
    );

    if (existing != null) {
      await ImageStorageService.instance
          .deleteImageIfExists(existing.screenshotPath);
      for (final photoPath in existing.proofPhotoPaths) {
        await ImageStorageService.instance.deleteImageIfExists(photoPath);
      }
    }
  }
}
