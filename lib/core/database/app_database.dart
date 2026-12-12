import 'dart:io';
import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

class StoreRecord {
  const StoreRecord({
    required this.id,
    required this.name,
    required this.ownerName,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String ownerName;
  final String createdAt;

  factory StoreRecord.fromMap(Map<String, Object?> map) => StoreRecord(
        id: map['id'] as String,
        name: map['name'] as String,
        ownerName: (map['owner_name'] as String?) ?? '',
        createdAt: map['created_at'] as String,
      );
}

class AppDatabase {
  AppDatabase._();

  static final instance = AppDatabase._();
  static const databaseName = 'shop_management.db';
  static const _uuid = Uuid();

  Database? _db;

  Future<String> get databasePath async =>
      p.join(await getDatabasesPath(), databaseName);

  Future<Database> get db async {
    if (_db != null && _db!.isOpen) return _db!;
    _db = await openDatabase(
      await databasePath,
      version: 2,
      onUpgrade: (database, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await database.execute(
            'ALTER TABLE customers ADD COLUMN total_due_paisa INTEGER NOT NULL DEFAULT 0',
          );
        }
      },
      onConfigure: (database) async {
        await database.execute('PRAGMA foreign_keys=ON');
      },
      onCreate: _create,
    );
    return _db!;
  }

  Future<void> _create(Database database, int version) async {
    await database.execute('''
      CREATE TABLE stores(
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        owner_name TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TRIGGER store_identity_lock
      BEFORE UPDATE OF id,name ON stores
      BEGIN SELECT RAISE(ABORT,'Store identity is permanent'); END
    ''');
    await database.execute('''
      CREATE TABLE areas(
        id TEXT PRIMARY KEY,
        store_id TEXT NOT NULL,
        name TEXT NOT NULL,
        created_at TEXT NOT NULL,
        UNIQUE(store_id,name),
        FOREIGN KEY(store_id) REFERENCES stores(id)
      )
    ''');
    await database.execute('''
      CREATE TABLE customers(
        id TEXT PRIMARY KEY,
        store_id TEXT NOT NULL,
        area_id TEXT,
        name TEXT NOT NULL,
        father_name TEXT NOT NULL DEFAULT '',
        village TEXT NOT NULL DEFAULT '',
        phone TEXT NOT NULL DEFAULT '',
        notes TEXT NOT NULL DEFAULT '',
        total_due_paisa INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        FOREIGN KEY(store_id) REFERENCES stores(id),
        FOREIGN KEY(area_id) REFERENCES areas(id)
      )
    ''');
    await database.execute(
      'CREATE INDEX customers_name_idx ON customers(store_id,name)',
    );
    await database.execute('''
      CREATE TABLE deposits(
        id TEXT PRIMARY KEY,
        store_id TEXT NOT NULL,
        customer_id TEXT NOT NULL,
        amount_paisa INTEGER NOT NULL CHECK(amount_paisa>0),
        remarks TEXT NOT NULL DEFAULT '',
        deposited_at TEXT NOT NULL,
        created_at TEXT NOT NULL,
        voided_at TEXT,
        FOREIGN KEY(store_id) REFERENCES stores(id),
        FOREIGN KEY(customer_id) REFERENCES customers(id)
      )
    ''');
    await database.execute(
      'CREATE INDEX deposits_date_idx ON deposits(store_id,deposited_at DESC)',
    );
    await database.execute('''
      CREATE TABLE settings(
        store_id TEXT NOT NULL,
        key TEXT NOT NULL,
        value TEXT NOT NULL,
        PRIMARY KEY(store_id,key),
        FOREIGN KEY(store_id) REFERENCES stores(id)
      )
    ''');
  }

  Future<StoreRecord?> getStore() async {
    final rows = await (await db).query('stores', limit: 1);
    return rows.isEmpty ? null : StoreRecord.fromMap(rows.first);
  }

  Future<StoreRecord> createStore(String name, String owner) async {
    final database = await db;
    final oldStore = await getStore();
    if (oldStore != null) return oldStore;

    final store = StoreRecord(
      id: _uuid.v4(),
      name: name.trim(),
      ownerName: owner.trim(),
      createdAt: DateTime.now().toIso8601String(),
    );
    await database.insert('stores', {
      'id': store.id,
      'name': store.name,
      'owner_name': store.ownerName,
      'created_at': store.createdAt,
    });
    await database.insert('settings', {
      'store_id': store.id,
      'key': 'language',
      'value': 'bn',
    });
    await database.insert('settings', {
      'store_id': store.id,
      'key': 'theme',
      'value': 'light',
    });
    return store;
  }

  Future<void> updateOwner(String id, String owner) async =>
      (await db).update('stores', {'owner_name': owner.trim()},
          where: 'id=?', whereArgs: [id]);

  Future<String?> setting(String storeId, String key) async {
    final rows = await (await db).query(
      'settings',
      columns: ['value'],
      where: 'store_id=? AND key=?',
      whereArgs: [storeId, key],
    );
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> setSetting(String storeId, String key, String value) async =>
      (await db).insert(
        'settings',
        {'store_id': storeId, 'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  Future<List<Map<String, Object?>>> customers(
    String storeId, {
    String search = '',
  }) async =>
      (await db).rawQuery('''
        SELECT c.*, a.name area_name,
          (SELECT COALESCE(SUM(amount_paisa),0) FROM deposits d
            WHERE d.customer_id=c.id AND d.voided_at IS NULL) total_paisa,
          MAX(0,c.total_due_paisa-COALESCE((SELECT SUM(amount_paisa)
            FROM deposits d WHERE d.customer_id=c.id AND d.voided_at IS NULL),0)) remaining_paisa
        FROM customers c LEFT JOIN areas a ON a.id=c.area_id
        WHERE c.store_id=? AND (c.name LIKE ? OR c.phone LIKE ? OR c.village LIKE ?)
        ORDER BY c.name COLLATE NOCASE
      ''', [storeId, '%$search%', '%$search%', '%$search%']);

  Future<List<Map<String, Object?>>> areas(String storeId) async =>
      (await db).query('areas', where: 'store_id=?', whereArgs: [storeId], orderBy: 'name');

  Future<List<Map<String, Object?>>> deposits(
    String storeId, {
    String? customerId,
  }) async =>
      (await db).rawQuery('''
        SELECT d.*, c.name customer_name, c.father_name, c.village
        FROM deposits d JOIN customers c ON c.id=d.customer_id
        WHERE d.store_id=? AND d.voided_at IS NULL
        ${customerId == null ? '' : 'AND d.customer_id=?'}
        ORDER BY d.deposited_at DESC
      ''', customerId == null ? [storeId] : [storeId, customerId]);

  Future<Map<String, Object?>> stats(String storeId) async {
    final rows = await (await db).rawQuery('''
      SELECT
        (SELECT COUNT(*) FROM customers WHERE store_id=?) customers,
        (SELECT COUNT(*) FROM areas WHERE store_id=?) areas,
        (SELECT COUNT(*) FROM deposits WHERE store_id=? AND voided_at IS NULL) deposit_count,
        (SELECT COALESCE(SUM(amount_paisa),0) FROM deposits WHERE store_id=? AND voided_at IS NULL) total,
        (SELECT COALESCE(SUM(amount_paisa),0) FROM deposits WHERE store_id=? AND voided_at IS NULL AND date(deposited_at)=date('now','localtime')) today,
        (SELECT COALESCE(SUM(total_due_paisa),0) FROM customers WHERE store_id=?) total_due,
        MAX(0,(SELECT COALESCE(SUM(total_due_paisa),0) FROM customers WHERE store_id=?) -
          (SELECT COALESCE(SUM(amount_paisa),0) FROM deposits WHERE store_id=? AND voided_at IS NULL)) remaining_due,
        (SELECT COUNT(*) FROM customers c WHERE c.store_id=? AND c.total_due_paisa > 0
          AND c.total_due_paisa <= (SELECT COALESCE(SUM(amount_paisa),0)
            FROM deposits d WHERE d.customer_id=c.id AND d.voided_at IS NULL)) paid_customers
    ''', [storeId, storeId, storeId, storeId, storeId, storeId, storeId, storeId, storeId]);
    return rows.first;
  }

  Future<void> saveCustomer(
    String storeId, {
    String? id,
    required String name,
    String father = '',
    String village = '',
    String phone = '',
    String notes = '',
    String? areaId,
    double totalDue = 0,
  }) async {
    if (totalDue < 0) throw ArgumentError('Due cannot be negative');
    final database = await db;
    final duePaisa = (totalDue * 100).round();
    if (id != null) {
      final paidRows = await database.rawQuery('''
        SELECT COALESCE(SUM(amount_paisa),0) paid FROM deposits
        WHERE customer_id=? AND voided_at IS NULL
      ''', [id]);
      final paid = (paidRows.first['paid'] as num).toInt();
      if (duePaisa < paid) {
        throw ArgumentError('Total due cannot be less than payments already collected');
      }
    }
    final values = <String, Object?>{
      'store_id': storeId,
      'area_id': areaId,
      'name': name.trim(),
      'father_name': father.trim(),
      'village': village.trim(),
      'phone': phone.trim(),
      'notes': notes.trim(),
      'total_due_paisa': duePaisa,
      'created_at': DateTime.now().toIso8601String(),
    };
    if (id == null) {
      await database.insert('customers', {'id': _uuid.v4(), ...values});
    } else {
      values.remove('created_at');
      await database.update('customers', values,
          where: 'id=? AND store_id=?', whereArgs: [id, storeId]);
    }
  }

  Future<void> saveArea(String storeId, String name, {String? id}) async {
    final database = await db;
    if (id == null) {
      await database.insert('areas', {
        'id': _uuid.v4(),
        'store_id': storeId,
        'name': name.trim(),
        'created_at': DateTime.now().toIso8601String(),
      });
    } else {
      await database.update('areas', {'name': name.trim()},
          where: 'id=? AND store_id=?', whereArgs: [id, storeId]);
    }
  }

  Future<void> addDeposit(
    String storeId,
    String customerId,
    double amount,
    String remarks,
  ) async {
    final paisa = (amount * 100).round();
    if (paisa <= 0) throw ArgumentError('Amount must be positive');
    final database = await db;
    await database.transaction((txn) async {
      final rows = await txn.rawQuery('''
        SELECT c.total_due_paisa-COALESCE((SELECT SUM(amount_paisa)
          FROM deposits WHERE customer_id=c.id AND voided_at IS NULL),0) remaining
        FROM customers c WHERE c.id=? AND c.store_id=?
      ''', [customerId, storeId]);
      if (rows.isEmpty) throw ArgumentError('Customer not found');
      final remaining = (rows.first['remaining'] as num).toInt();
      if (paisa > remaining) throw ArgumentError('Payment exceeds remaining due');
      final now = DateTime.now().toIso8601String();
      await txn.insert('deposits', {
        'id': _uuid.v4(),
        'store_id': storeId,
        'customer_id': customerId,
        'amount_paisa': paisa,
        'remarks': remarks.trim(),
        'deposited_at': now,
        'created_at': now,
      });
    });
  }

  Future<void> voidDeposit(String id) async => (await db).update(
        'deposits',
        {'voided_at': DateTime.now().toIso8601String()},
        where: 'id=? AND voided_at IS NULL',
        whereArgs: [id],
      );

  Future<File> createBackupFile() async {
    final database = await db;
    await database.rawQuery('PRAGMA wal_checkpoint(FULL)');
    final source = File(await databasePath);
    if (!await source.exists()) throw StateError('Database file not found');

    final archive = Archive();
    final databaseBytes = await source.readAsBytes();
    archive.addFile(ArchiveFile('shop_management.db', databaseBytes.length, databaseBytes));

    final store = await getStore();
    if (store != null) {
      final profilePath = await setting(store.id, 'profile_image');
      if (profilePath != null && await File(profilePath).exists()) {
        final imageBytes = await File(profilePath).readAsBytes();
        archive.addFile(ArchiveFile(
          'profile_image${p.extension(profilePath)}',
          imageBytes.length,
          imageBytes,
        ));
      }
    }

    final zipped = ZipEncoder().encode(archive);
    if (zipped == null) throw StateError('Could not create backup archive');
    final temp = await getTemporaryDirectory();
    final backup = File(p.join(
      temp.path,
      'shop_backup_${DateTime.now().millisecondsSinceEpoch}.zip',
    ));
    return backup.writeAsBytes(zipped, flush: true);
  }

  Future<void> restoreBackup(String sourcePath) async {
    final source = File(sourcePath);
    if (!await source.exists()) throw ArgumentError('Backup file not found');

    final bytes = await source.readAsBytes();
    List<int> databaseBytes;
    List<int>? profileBytes;
    String profileExtension = '.jpg';

    if (bytes.length >= 4 && bytes[0] == 0x50 && bytes[1] == 0x4b) {
      final decoded = ZipDecoder().decodeBytes(bytes);
      final databaseFile = decoded.findFile('shop_management.db');
      if (databaseFile == null) {
        throw FormatException('Backup archive does not contain a shop database');
      }
      databaseBytes = List<int>.from(databaseFile.content as List<int>);
      ArchiveFile? profileFile;
      for (final file in decoded.files) {
        if (file.name.startsWith('profile_image.')) {
          profileFile = file;
          break;
        }
      }
      if (profileFile != null) {
        profileBytes = List<int>.from(profileFile.content as List<int>);
        profileExtension = p.extension(profileFile.name);
      }
    } else {
      databaseBytes = bytes;
    }

    const sqliteHeader = 'SQLite format 3\u0000';
    if (databaseBytes.length < sqliteHeader.length ||
        ascii.decode(databaseBytes.take(sqliteHeader.length).toList(), allowInvalid: true) != sqliteHeader) {
      throw FormatException('Selected file is not a valid shop backup');
    }

    // Validate and migrate a temporary copy first, so a bad file cannot erase current data.
    final tempDirectory = await getTemporaryDirectory();
    final stagedPath = p.join(tempDirectory.path, 'shop_restore_validation.db');
    final stagedFile = File(stagedPath);
    if (await stagedFile.exists()) await stagedFile.delete();
    await stagedFile.writeAsBytes(databaseBytes, flush: true);

    Database? validationDatabase;
    try {
      validationDatabase = await openDatabase(
        stagedPath,
        version: 2,
        onUpgrade: (database, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await database.execute(
              'ALTER TABLE customers ADD COLUMN total_due_paisa INTEGER NOT NULL DEFAULT 0',
            );
          }
        },
        onConfigure: (database) async {
          await database.execute('PRAGMA foreign_keys=ON');
        },
      );
      final tables = await validationDatabase.query(
        'sqlite_master',
        columns: ['name'],
        where: 'type=? AND name=?',
        whereArgs: ['table', 'stores'],
      );
      if (tables.isEmpty) throw FormatException('Backup does not contain a shop database');
      final stores = await validationDatabase.query('stores', limit: 1);
      if (stores.isEmpty) throw FormatException('Backup has no shop profile');
    } finally {
      if (validationDatabase != null && validationDatabase.isOpen) {
        await validationDatabase.close();
      }
    }

    if (_db != null && _db!.isOpen) await _db!.close();
    _db = null;
    final targetPath = await databasePath;
    await deleteDatabase(targetPath);
    await stagedFile.copy(targetPath);
    await stagedFile.delete();

    await db;
    final restoredStore = await getStore();
    if (restoredStore == null) {
      throw FormatException('Backup has no shop profile');
    }
    if (profileBytes != null) {
      final documents = await getApplicationDocumentsDirectory();
      final profilePath = p.join(documents.path, 'store_profile$profileExtension');
      await File(profilePath).writeAsBytes(profileBytes, flush: true);
      await setSetting(restoredStore.id, 'profile_image', profilePath);
    } else {
      await setSetting(restoredStore.id, 'profile_image', '');
    }
  }
}
