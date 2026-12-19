import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app_system/data/store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late GymStore store;

  setUp(() async {
    sqfliteFfiInit();
    final db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    store = await GymStore.open(database: db);
  });

  tearDown(() async {
    await store.dispose();
  });

  test('admin credentials authenticate', () async {
    expect((await store.login('admin', 'Admin@12345'))?['role'], 'admin');
  });

  test('admin can create a persistent member record', () async {
    expect((await store.login('admin', 'Admin@12345'))?['role'], 'admin');
    await store.save(sections.first, {'name': 'Amina Test'}, actor: 'admin');
    expect(await store.count('members'), 1);
    final rows = await store.rows('members');
    expect(rows.single['name'], 'Amina Test');
  });

  test('invalid credentials do not authenticate', () async {
    expect(await store.login('admin', 'incorrect'), isNull);
  });

  test('staff account can be created and authenticated', () async {
    await store.createUser(
      username: 'staff1',
      password: 'Staff@12345',
      role: 'staff',
      actor: 'admin',
    );
    expect((await store.login('staff1', 'Staff@12345'))?['role'], 'staff');
  });

  test('backup and restore preserve records', () async {
    await store.save(sections.first, {'name': 'Backup Member'}, actor: 'admin');
    final backup = await store.backup();
    await store.delete(sections.first, (await store.rows('members')).single['id'] as int, 'admin');
    await store.restore(backup, 'admin');
    expect((await store.rows('members')).single['name'], 'Backup Member');
  });
}
