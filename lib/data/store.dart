import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

class FieldSpec {
  const FieldSpec(this.name, this.label, {this.required = false});

  final String name;
  final String label;
  final bool required;
}

class SectionSpec {
  const SectionSpec(this.name, this.table, this.icon, this.fields);

  final String name;
  final String table;
  final IconData icon;
  final List<FieldSpec> fields;
}

const sections = <SectionSpec>[
  SectionSpec('Members', 'members', Icons.people_alt_outlined, [
    FieldSpec('name', 'Full name', required: true),
    FieldSpec('phone', 'Phone'),
    FieldSpec('email', 'Email'),
    FieldSpec('plan', 'Membership plan'),
    FieldSpec('start_date', 'Start date (YYYY-MM-DD)'),
    FieldSpec('end_date', 'End date (YYYY-MM-DD)'),
    FieldSpec('status', 'Status (Active/Paused/Expired)'),
  ]),
  SectionSpec('Plans', 'plans', Icons.card_membership_outlined, [
    FieldSpec('name', 'Plan name', required: true),
    FieldSpec('duration', 'Duration (days)'),
    FieldSpec('price', 'Price'),
    FieldSpec('description', 'Description'),
  ]),
  SectionSpec('Payments', 'payments', Icons.payments_outlined, [
    FieldSpec('member', 'Member', required: true),
    FieldSpec('amount', 'Amount', required: true),
    FieldSpec('date', 'Payment date (YYYY-MM-DD)'),
    FieldSpec('method', 'Method'),
    FieldSpec('status', 'Status'),
  ]),
  SectionSpec('Attendance', 'attendance', Icons.fact_check_outlined, [
    FieldSpec('member', 'Member', required: true),
    FieldSpec('date', 'Date (YYYY-MM-DD)'),
    FieldSpec('check_in', 'Check-in time'),
    FieldSpec('check_out', 'Check-out time'),
  ]),
  SectionSpec('Trainers', 'trainers', Icons.fitness_center_outlined, [
    FieldSpec('name', 'Full name', required: true),
    FieldSpec('phone', 'Phone'),
    FieldSpec('specialty', 'Specialty'),
    FieldSpec('status', 'Status'),
  ]),
  SectionSpec('Classes', 'classes', Icons.groups_2_outlined, [
    FieldSpec('name', 'Class name', required: true),
    FieldSpec('trainer', 'Trainer'),
    FieldSpec('schedule', 'Schedule'),
    FieldSpec('capacity', 'Capacity'),
  ]),
  SectionSpec('Expenses', 'expenses', Icons.receipt_long_outlined, [
    FieldSpec('description', 'Description', required: true),
    FieldSpec('amount', 'Amount', required: true),
    FieldSpec('date', 'Date (YYYY-MM-DD)'),
    FieldSpec('category', 'Category'),
  ]),
  SectionSpec('Staff', 'staff', Icons.badge_outlined, [
    FieldSpec('name', 'Full name', required: true),
    FieldSpec('role', 'Job title'),
    FieldSpec('phone', 'Phone'),
    FieldSpec('email', 'Email'),
    FieldSpec('status', 'Status'),
  ]),
  SectionSpec('Reports', 'reports', Icons.assessment_outlined, [
    FieldSpec('name', 'Report name', required: true),
    FieldSpec('period', 'Period'),
    FieldSpec('notes', 'Notes'),
  ]),
  SectionSpec('Notifications', 'notifications', Icons.notifications_outlined, [
    FieldSpec('title', 'Title', required: true),
    FieldSpec('message', 'Message'),
    FieldSpec('date', 'Date'),
    FieldSpec('status', 'Status'),
  ]),
  SectionSpec('Settings', 'settings', Icons.settings_outlined, [
    FieldSpec('key', 'Setting name', required: true),
    FieldSpec('value', 'Setting value'),
  ]),
];

const _systemTables = ['users', 'audit_logs'];

class GymStore {
  GymStore(this.db);

  final Database db;

  static Future<GymStore> open({Database? database}) async {
    if (database != null) {
      await _createSchema(database);
      return GymStore(database);
    }
    late DatabaseFactory factory;
    late String databasePath;
    if (kIsWeb) {
      factory = databaseFactoryFfiWeb;
      databasePath = 'khey_rmawaaye_gym.db';
    } else if (Platform.isAndroid || Platform.isIOS) {
      factory = databaseFactory;
      databasePath = p.join(await getDatabasesPath(), 'khey_rmawaaye_gym.db');
    } else {
      sqfliteFfiInit();
      factory = databaseFactoryFfi;
      final directory = await getApplicationDocumentsDirectory();
      databasePath = p.join(directory.path, 'khey_rmawaaye_gym.db');
    }
    final db = await factory.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) => _createSchema(db),
      ),
    );
    return GymStore(db);
  }

  static Future<void> _createSchema(DatabaseExecutor db) async {
    for (final section in sections) {
      final columns = section.fields.map((field) => '"${field.name}" TEXT');
      await db.execute(
        'CREATE TABLE IF NOT EXISTS "${section.table}" (id INTEGER PRIMARY KEY AUTOINCREMENT, created_at TEXT NOT NULL, ${columns.join(', ')})',
      );
    }
    await db.execute(
      'CREATE TABLE IF NOT EXISTS users (id INTEGER PRIMARY KEY AUTOINCREMENT, username TEXT UNIQUE NOT NULL, password_hash TEXT NOT NULL, role TEXT NOT NULL, created_at TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS audit_logs (id INTEGER PRIMARY KEY AUTOINCREMENT, action TEXT NOT NULL, details TEXT NOT NULL, actor TEXT NOT NULL, created_at TEXT NOT NULL)',
    );
    final users = await db.query(
      'users',
      where: 'username = ?',
      whereArgs: ['admin'],
      limit: 1,
    );
    if (users.isEmpty) {
      await db.insert('users', {
        'username': 'admin',
        'password_hash': _hash('Admin@12345'),
        'role': 'admin',
        'created_at': DateTime.now().toIso8601String(),
      });
    }
  }

  static String _hash(String password) =>
      sha256.convert(utf8.encode(password)).toString();

  Future<Map<String, Object?>?> login(String username, String password) async {
    final rows = await db.query(
      'users',
      where: 'username = ? AND password_hash = ?',
      whereArgs: [username.trim(), _hash(password)],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    await log('login', 'Signed in', username.trim());
    return rows.single;
  }

  Future<List<Map<String, Object?>>> rows(
    String table, {
    String query = '',
  }) async {
    if (!_validTable(table)) throw ArgumentError.value(table);
    final spec = _section(table);
    final whereArgs = <Object?>[];
    String? where;
    if (query.trim().isNotEmpty && spec != null) {
      where = spec.fields.map((field) => '"${field.name}" LIKE ?').join(' OR ');
      whereArgs.addAll(List.filled(spec.fields.length, '%${query.trim()}%'));
    }
    return db.query(
      table,
      where: where,
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'id DESC',
    );
  }

  Future<int> count(String table) async {
    if (!_validTable(table)) throw ArgumentError.value(table);
    final result = await db.rawQuery('SELECT COUNT(*) AS count FROM "$table"');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> save(
    SectionSpec section,
    Map<String, String> values, {
    int? id,
    required String actor,
  }) async {
    final data = <String, Object?>{
      for (final field in section.fields)
        field.name: values[field.name]?.trim() ?? '',
    };
    if (id == null) {
      data['created_at'] = DateTime.now().toIso8601String();
      await db.insert(section.table, data);
    } else {
      await db.update(section.table, data, where: 'id = ?', whereArgs: [id]);
    }
    await log(
      id == null ? 'create' : 'update',
      '${section.name} ${id ?? 'record'}',
      actor,
    );
  }

  Future<void> delete(SectionSpec section, int id, String actor) async {
    await db.delete(section.table, where: 'id = ?', whereArgs: [id]);
    await log('delete', '${section.name} #$id', actor);
  }

  Future<void> log(String action, String details, String actor) async {
    await db.insert('audit_logs', {
      'action': action,
      'details': details,
      'actor': actor,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, Object?>>> auditLogs() =>
      db.query('audit_logs', orderBy: 'id DESC', limit: 100);

  Future<List<Map<String, Object?>>> users() async {
    final rows = await db.query(
      'users',
      columns: ['id', 'username', 'role', 'created_at'],
      orderBy: 'username',
    );
    return rows;
  }

  Future<void> createUser({
    required String username,
    required String password,
    required String role,
    required String actor,
  }) async {
    if (username.trim().isEmpty || password.length < 8) {
      throw ArgumentError(
        'Provide a username and a password of at least 8 characters.',
      );
    }
    if (!{'admin', 'staff'}.contains(role)) throw ArgumentError.value(role);
    await db.insert('users', {
      'username': username.trim(),
      'password_hash': _hash(password),
      'role': role,
      'created_at': DateTime.now().toIso8601String(),
    });
    await log('create', 'Created $role account ${username.trim()}', actor);
  }

  Future<void> deleteUser(int id, String actor) async {
    final user = await db.query(
      'users',
      columns: ['username'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (user.isEmpty || user.single['username'] == 'admin') {
      throw StateError('The default admin account cannot be removed.');
    }
    await db.delete('users', where: 'id = ?', whereArgs: [id]);
    await log('delete', 'Removed account ${user.single['username']}', actor);
  }

  Future<Map<String, dynamic>> backup() async {
    final data = <String, dynamic>{
      'format': 1,
      'createdAt': DateTime.now().toIso8601String(),
    };
    for (final table in [
      ...sections.map((section) => section.table),
      ..._systemTables,
    ]) {
      data[table] = await db.query(table);
    }
    return data;
  }

  Future<void> restore(Map<String, dynamic> backup, String actor) async {
    if (backup['format'] != 1) {
      throw const FormatException('Unsupported backup format');
    }
    await db.transaction((txn) async {
      for (final table in [
        ...sections.map((section) => section.table),
        ..._systemTables,
      ]) {
        final records = backup[table];
        if (records is! List) throw FormatException('Backup is missing $table');
        await txn.delete(table);
        for (final record in records) {
          if (record is! Map) throw FormatException('Invalid $table record');
          await txn.insert(table, Map<String, Object?>.from(record));
        }
      }
    });
    await log('restore', 'Restored JSON backup', actor);
  }

  Future<void> dispose() => db.close();

  bool _validTable(String table) =>
      sections.any((section) => section.table == table) ||
      _systemTables.contains(table);

  SectionSpec? _section(String table) {
    for (final section in sections) {
      if (section.table == table) return section;
    }
    return null;
  }
}
