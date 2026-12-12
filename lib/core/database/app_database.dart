import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

class StoreRecord {
  const StoreRecord({required this.id, required this.name, required this.ownerName, required this.createdAt});
  final String id, name, ownerName, createdAt;
  factory StoreRecord.fromMap(Map<String, Object?> m) => StoreRecord(
    id: m['id'] as String, name: m['name'] as String,
    ownerName: (m['owner_name'] as String?) ?? '', createdAt: m['created_at'] as String);
}

class AppDatabase {
  AppDatabase._();
  static final instance = AppDatabase._();
  static const databaseName = 'shop_management.db';
  static const _uuid = Uuid();
  Database? _db;
  Future<Database> get db async {
    if (_db != null && _db!.isOpen) return _db!;
    final path = p.join(await getDatabasesPath(), databaseName);
    _db = await openDatabase(path, version: 1, onConfigure: (d) async => d.execute('PRAGMA foreign_keys=ON'), onCreate: _create);
    return _db!;
  }
  Future<void> _create(Database d, int v) async {
    await d.execute('CREATE TABLE stores(id TEXT PRIMARY KEY, name TEXT NOT NULL, owner_name TEXT NOT NULL DEFAULT "", created_at TEXT NOT NULL)');
    await d.execute("CREATE TRIGGER store_identity_lock BEFORE UPDATE OF id,name ON stores BEGIN SELECT RAISE(ABORT,'Store identity is permanent'); END");
    await d.execute('CREATE TABLE areas(id TEXT PRIMARY KEY, store_id TEXT NOT NULL, name TEXT NOT NULL, created_at TEXT NOT NULL, UNIQUE(store_id,name), FOREIGN KEY(store_id) REFERENCES stores(id))');
    await d.execute('CREATE TABLE customers(id TEXT PRIMARY KEY, store_id TEXT NOT NULL, area_id TEXT, name TEXT NOT NULL, father_name TEXT NOT NULL DEFAULT "", village TEXT NOT NULL DEFAULT "", phone TEXT NOT NULL DEFAULT "", notes TEXT NOT NULL DEFAULT "", created_at TEXT NOT NULL, FOREIGN KEY(store_id) REFERENCES stores(id), FOREIGN KEY(area_id) REFERENCES areas(id))');
    await d.execute('CREATE INDEX customers_name_idx ON customers(store_id,name)');
    await d.execute('CREATE TABLE deposits(id TEXT PRIMARY KEY, store_id TEXT NOT NULL, customer_id TEXT NOT NULL, amount_paisa INTEGER NOT NULL CHECK(amount_paisa>0), remarks TEXT NOT NULL DEFAULT "", deposited_at TEXT NOT NULL, created_at TEXT NOT NULL, voided_at TEXT, FOREIGN KEY(store_id) REFERENCES stores(id), FOREIGN KEY(customer_id) REFERENCES customers(id))');
    await d.execute('CREATE INDEX deposits_date_idx ON deposits(store_id,deposited_at DESC)');
    await d.execute('CREATE TABLE settings(store_id TEXT NOT NULL, key TEXT NOT NULL, value TEXT NOT NULL, PRIMARY KEY(store_id,key), FOREIGN KEY(store_id) REFERENCES stores(id))');
  }
  Future<StoreRecord?> getStore() async { final r=await (await db).query('stores',limit:1); return r.isEmpty?null:StoreRecord.fromMap(r.first); }
  Future<StoreRecord> createStore(String name,String owner) async {
    final d=await db; final old=await getStore(); if(old!=null)return old;
    final s=StoreRecord(id:_uuid.v4(),name:name.trim(),ownerName:owner.trim(),createdAt:DateTime.now().toIso8601String());
    await d.insert('stores',{'id':s.id,'name':s.name,'owner_name':s.ownerName,'created_at':s.createdAt});
    await d.insert('settings',{'store_id':s.id,'key':'language','value':'bn'});
    await d.insert('settings',{'store_id':s.id,'key':'theme','value':'dark'}); return s;
  }
  Future<void> updateOwner(String id,String owner) async => (await db).update('stores',{'owner_name':owner.trim()},where:'id=?',whereArgs:[id]);
  Future<String?> setting(String id,String key) async {final r=await (await db).query('settings',columns:['value'],where:'store_id=? AND key=?',whereArgs:[id,key]);return r.isEmpty?null:r.first['value'] as String;}
  Future<void> setSetting(String id,String key,String value) async => (await db).insert('settings',{'store_id':id,'key':key,'value':value},conflictAlgorithm:ConflictAlgorithm.replace);
  Future<List<Map<String,Object?>>> customers(String sid,{String search=''}) async => (await db).rawQuery('''SELECT c.*,a.name area_name,(SELECT COALESCE(SUM(amount_paisa),0) FROM deposits d WHERE d.customer_id=c.id AND d.voided_at IS NULL) total_paisa FROM customers c LEFT JOIN areas a ON a.id=c.area_id WHERE c.store_id=? AND (c.name LIKE ? OR c.phone LIKE ? OR c.village LIKE ?) ORDER BY c.name COLLATE NOCASE''',[sid,'%$search%','%$search%','%$search%']);
  Future<List<Map<String,Object?>>> areas(String sid) async => (await db).query('areas',where:'store_id=?',whereArgs:[sid],orderBy:'name');
  Future<List<Map<String,Object?>>> deposits(String sid,{String? customerId}) async => (await db).rawQuery('''SELECT d.*,c.name customer_name,c.father_name,c.village FROM deposits d JOIN customers c ON c.id=d.customer_id WHERE d.store_id=? AND d.voided_at IS NULL ${customerId==null?'':'AND d.customer_id=?'} ORDER BY d.deposited_at DESC''',customerId==null?[sid]:[sid,customerId]);
  Future<Map<String,Object?>> stats(String sid) async {final r=await (await db).rawQuery('''SELECT (SELECT COUNT(*) FROM customers WHERE store_id=?) customers,(SELECT COUNT(*) FROM deposits WHERE store_id=? AND voided_at IS NULL) deposit_count,(SELECT COALESCE(SUM(amount_paisa),0) FROM deposits WHERE store_id=? AND voided_at IS NULL) total,(SELECT COALESCE(SUM(amount_paisa),0) FROM deposits WHERE store_id=? AND voided_at IS NULL AND date(deposited_at)=date('now','localtime')) today''',[sid,sid,sid,sid]);return r.first;}
  Future<void> saveCustomer(String sid,{String? id,required String name,String father='',String village='',String phone='',String notes='',String? areaId}) async {final d=await db; final m={'store_id':sid,'area_id':areaId,'name':name.trim(),'father_name':father.trim(),'village':village.trim(),'phone':phone.trim(),'notes':notes.trim(),'created_at':DateTime.now().toIso8601String()}; if(id==null) await d.insert('customers',{'id':_uuid.v4(),...m}); else {m.remove('created_at');await d.update('customers',m,where:'id=? AND store_id=?',whereArgs:[id,sid]);}}
  Future<void> saveArea(String sid,String name,{String? id}) async {final d=await db;if(id==null)await d.insert('areas',{'id':_uuid.v4(),'store_id':sid,'name':name.trim(),'created_at':DateTime.now().toIso8601String()});else await d.update('areas',{'name':name.trim()},where:'id=? AND store_id=?',whereArgs:[id,sid]);}
  Future<void> addDeposit(String sid,String customerId,double amount,String remarks) async {if(amount<=0)throw ArgumentError('Amount must be positive');final now=DateTime.now().toIso8601String();await (await db).insert('deposits',{'id':_uuid.v4(),'store_id':sid,'customer_id':customerId,'amount_paisa':(amount*100).round(),'remarks':remarks.trim(),'deposited_at':now,'created_at':now});}
  Future<void> voidDeposit(String id) async => (await db).update('deposits',{'voided_at':DateTime.now().toIso8601String()},where:'id=?',whereArgs:[id]);
}
