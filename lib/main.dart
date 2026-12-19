import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart' as xls;
import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:gym_app_system/data/store.dart';

const _blue = Color(0xFF1557B0);
 const _ink = Color(0xFF172B4D);
const _canvas = Color(0xFFF4F7FB);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await GymStore.open();
  runApp(GymApp(store: store));
}

class GymApp extends StatelessWidget {
  const GymApp({required this.store, super.key});

  final GymStore store;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'KHEY RMAWAAYE GYM SYSTEM',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: _blue),
      scaffoldBackgroundColor: _canvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: _ink,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        filled: true,
        fillColor: Colors.white,
      ),
    ),
    home: LoginPage(store: store),
  );
}

class LoginPage extends StatefulWidget {
  const LoginPage({required this.store, super.key});
  final GymStore store;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  Future<void> _signIn() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final user = await widget.store.login(_username.text, _password.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (user == null) {
      setState(() => _error = 'Username or password is incorrect.');
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => GymHome(store: widget.store, user: user),
      ),
    );
  }

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const CircleAvatar(
                    radius: 34,
                    backgroundColor: _blue,
                    child: Icon(
                      Icons.fitness_center,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'KHEY RMAWAAYE\nGYM SYSTEM',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w900, color: _ink),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Sign in to manage your gym',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 26),
                  TextField(
                    controller: _username,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Username',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    onSubmitted: (_) => _signIn(),
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: const TextStyle(color: Colors.red)),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _busy ? null : _signIn,
                    child: Text(_busy ? 'Signing in…' : 'Sign in'),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'First login: admin  ·  Admin@12345',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black54, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class GymHome extends StatefulWidget {
  const GymHome({required this.store, required this.user, super.key});
  final GymStore store;
  final Map<String, Object?> user;

  @override
  State<GymHome> createState() => _GymHomeState();
}

class _GymHomeState extends State<GymHome> {
  String _page = 'Dashboard';
  int _refresh = 0;
  String get _role => '${widget.user['role']}';
  String get _actor => '${widget.user['username']}';

  List<SectionSpec> get _visibleSections => sections.where((section) {
    if (_role == 'admin') return true;
    return !{'Staff', 'Reports', 'Settings'}.contains(section.name);
  }).toList();

  Future<void> _logout() async {
    widget.store.log('logout', 'Signed out', _actor);
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => LoginPage(store: widget.store)),
      (_) => false,
    );
  }

  void _navigate(String page) {
    setState(() {
      _page = page;
      _refresh++;
    });
    if (MediaQuery.sizeOf(context).width < 820) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 820;
    final navItems = [
      'Dashboard',
      ..._visibleSections.map((section) => section.name),
      'Audit log',
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(_page, style: const TextStyle(fontWeight: FontWeight.w700)),
        leading: compact
            ? null
            : const Padding(
                padding: EdgeInsets.all(14),
                child: Icon(Icons.fitness_center, color: _blue),
              ),
        actions: [
          if (!compact)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Center(child: Text('$_actor  ·  ${_role.toUpperCase()}')),
            ),
          IconButton(
            tooltip: 'Logout',
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: compact
          ? Drawer(
              child: SafeArea(
                child: Column(
                  children: [
                    const _Brand(),
                    Expanded(
                      child: ListView(
                        children: [
                          for (final item in navItems)
                            _NavigationTile(
                              label: item,
                              selected: item == _page,
                              onTap: () => _navigate(item),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
      body: Row(
        children: [
          if (!compact)
            SizedBox(
              width: 244,
              child: Material(
                color: Colors.white,
                child: Column(
                  children: [
                    const _Brand(),
                    Expanded(
                      child: ListView(
                        children: [
                          for (final item in navItems)
                            _NavigationTile(
                              label: item,
                              selected: item == _page,
                              onTap: () => _navigate(item),
                            ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        '$_actor  ·  ${_role.toUpperCase()}',
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: KeyedSubtree(
              key: ValueKey('$_page-$_refresh'),
              child: _pageBody(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pageBody() {
    if (_page == 'Dashboard') {
      return DashboardView(store: widget.store, actor: _actor);
    }
    if (_page == 'Audit log') return AuditLogView(store: widget.store);
    if (_page == 'Settings') {
      return SettingsPage(store: widget.store, actor: _actor);
    }
    final section = sections.where((item) => item.name == _page).firstOrNull;
    if (section == null) return const Center(child: Text('Page unavailable'));
    return RecordsPage(
      store: widget.store,
      section: section,
      actor: _actor,
      canManage:
          _role == 'admin' ||
          !{'Staff', 'Reports', 'Settings'}.contains(section.name),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(18, 24, 18, 22),
    child: const Row(
      children: [
        CircleAvatar(
          backgroundColor: _blue,
          child: Icon(Icons.fitness_center, color: Colors.white),
        ),
        SizedBox(width: 12),
        Expanded(
          child: Text(
            'KHEY RMAWAAYE\nGYM SYSTEM',
            style: TextStyle(fontWeight: FontWeight.w900, height: 1.15),
          ),
        ),
      ],
    ),
  );
}

class _NavigationTile extends StatelessWidget {
  const _NavigationTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = label == 'Dashboard'
        ? Icons.dashboard_outlined
        : label == 'Audit log'
        ? Icons.history
        : sections
                  .where((section) => section.name == label)
                  .firstOrNull
                  ?.icon ??
              Icons.circle_outlined;
    return ListTile(
      selected: selected,
      selectedTileColor: const Color(0xFFE9F1FC),
      selectedColor: _blue,
      leading: Icon(icon),
      title: Text(label),
      onTap: onTap,
    );
  }
}

class DashboardView extends StatelessWidget {
  const DashboardView({required this.store, required this.actor, super.key});
  final GymStore store;
  final String actor;

  @override
  Widget build(BuildContext context) => FutureBuilder<_DashboardData>(
    future: _load(),
    builder: (context, snapshot) {
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final data = snapshot.data!;
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Gym overview',
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.w800, color: _ink),
          ),
          const SizedBox(height: 6),
          const Text('Live totals from your local gym database.'),
          const SizedBox(height: 22),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth < 620 ? 2 : 4;
              final metrics = [
                _Metric('Members', data.members, Icons.people_alt_outlined),
                _Metric('Plans', data.plans, Icons.card_membership_outlined),
                _Metric('Payments', data.payments, Icons.payments_outlined),
                _Metric('Staff', data.staff, Icons.badge_outlined),
              ];
              return GridView.count(
                crossAxisCount: columns,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: columns == 2 ? 1.55 : 1.8,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: metrics
                    .map((metric) => _MetricCard(metric: metric))
                    .toList(),
              );
            },
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final chart = _Panel(
                title: 'Monthly revenue',
                child: SizedBox(
                  height: 260,
                  child: RevenueChart(values: data.monthlyRevenue),
                ),
              );
              final activity = _Panel(
                title: 'Recent activity',
                child: data.activity.isEmpty
                    ? const _EmptyState('No activity has been recorded yet.')
                    : Column(
                        children: data.activity
                            .map(
                              (row) => ListTile(
                                dense: true,
                                leading: const Icon(
                                  Icons.check_circle_outline,
                                  color: _blue,
                                ),
                                title: Text('${row['details']}'),
                                subtitle: Text(
                                  '${row['actor']} · ${row['created_at']}',
                                ),
                              ),
                            )
                            .toList(),
                      ),
              );
              if (constraints.maxWidth < 800) {
                return Column(
                  children: [chart, const SizedBox(height: 16), activity],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: chart),
                  const SizedBox(width: 16),
                  Expanded(flex: 2, child: activity),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          _Panel(
            title: 'Quick actions',
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final section in sections.take(5))
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => _QuickRecords(
                          store: store,
                          section: section,
                          actor: actor,
                        ),
                      ),
                    ),
                    icon: Icon(section.icon),
                    label: Text('Manage ${section.name.toLowerCase()}'),
                  ),
              ],
            ),
          ),
        ],
      );
    },
  );

  Future<_DashboardData> _load() async {
    final counts = <String, int>{};
    for (final table in ['members', 'plans', 'payments', 'staff']) {
      counts[table] = await store.count(table);
    }
    final months = List<double>.filled(12, 0);
    final paymentRows = await store.db.query(
      'payments',
      columns: ['amount', 'date'],
    );
    for (final row in paymentRows) {
      final date = DateTime.tryParse('${row['date']}');
      final value = double.tryParse('${row['amount']}') ?? 0;
      if (date != null && date.year == DateTime.now().year) {
        months[date.month - 1] += value;
      }
    }
    return _DashboardData(
      members: counts['members']!,
      plans: counts['plans']!,
      payments: counts['payments']!,
      staff: counts['staff']!,
      monthlyRevenue: months,
      activity: await store.auditLogs().then((rows) => rows.take(5).toList()),
    );
  }
}

class _QuickRecords extends StatelessWidget {
  const _QuickRecords({
    required this.store,
    required this.section,
    required this.actor,
  });
  final GymStore store;
  final SectionSpec section;
  final String actor;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(section.name)),
    body: RecordsPage(
      store: store,
      section: section,
      actor: actor,
      canManage: true,
    ),
  );
}

class _DashboardData {
  const _DashboardData({
    required this.members,
    required this.plans,
    required this.payments,
    required this.staff,
    required this.monthlyRevenue,
    required this.activity,
  });
  final int members;
  final int plans;
  final int payments;
  final int staff;
  final List<double> monthlyRevenue;
  final List<Map<String, Object?>> activity;
}

class _Metric {
  const _Metric(this.name, this.value, this.icon);
  final String name;
  final int value;
  final IconData icon;
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.metric});
  final _Metric metric;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(metric.icon, color: _blue),
          const SizedBox(height: 8),
          Text(
            '${metric.value}',
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
          ),
          Text(metric.name, style: const TextStyle(color: Colors.black54)),
        ],
      ),
    ),
  );
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    ),
  );
}

class RevenueChart extends StatelessWidget {
  const RevenueChart({required this.values, super.key});
  final List<double> values;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _BarChartPainter(values),
    child: const SizedBox.expand(),
  );
}

class _BarChartPainter extends CustomPainter {
  _BarChartPainter(this.values);
  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    const labels = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    const left = 36.0;
    const bottom = 24.0;
    final width = size.width - left - 6;
    final height = size.height - bottom - 8;
    final maxValue = values.fold<double>(
      1,
      (max, value) => value > max ? value : max,
    );
    final grid = Paint()..color = const Color(0xFFE5EAF1);
    final text = TextPainter(textDirection: TextDirection.ltr);
    for (var line = 0; line < 4; line++) {
      final y = height * line / 3 + 4;
      canvas.drawLine(Offset(left, y), Offset(size.width, y), grid);
    }
    final slot = width / labels.length;
    for (var index = 0; index < labels.length; index++) {
      final value = values[index];
      final barHeight = height * value / maxValue;
      final bar = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          left + slot * index + slot * 0.24,
          height - barHeight + 4,
          slot * 0.52,
          barHeight,
        ),
        const Radius.circular(4),
      );
      canvas.drawRRect(bar, Paint()..color = _blue);
      text.text = TextSpan(
        text: labels[index],
        style: const TextStyle(fontSize: 9, color: Colors.black54),
      );
      text.layout();
      text.paint(
        canvas,
        Offset(left + slot * index + (slot - text.width) / 2, size.height - 14),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter oldDelegate) =>
      oldDelegate.values != values;
}

class RecordsPage extends StatefulWidget {
  const RecordsPage({
    required this.store,
    required this.section,
    required this.actor,
    required this.canManage,
    super.key,
  });
  final GymStore store;
  final SectionSpec section;
  final String actor;
  final bool canManage;

  @override
  State<RecordsPage> createState() => _RecordsPageState();
}

class _RecordsPageState extends State<RecordsPage> {
  final _search = TextEditingController();
  String _query = '';
  String _status = 'All';

  Future<void> _reload() async {
    if (mounted) setState(() {});
  }

  Future<void> _edit({Map<String, Object?>? record}) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _RecordDialog(
        section: widget.section,
        record: record,
        store: widget.store,
        actor: widget.actor,
      ),
    );
    if (saved == true) _reload();
  }

  Future<void> _delete(Map<String, Object?> record) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete record?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes == true) {
      await widget.store.delete(
        widget.section,
        record['id'] as int,
        widget.actor,
      );
      _reload();
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: MediaQuery.sizeOf(context).width < 700
                  ? double.infinity
                  : 360,
              child: TextField(
                controller: _search,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: 'Search ${widget.section.name.toLowerCase()}',
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _search.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.clear),
                        ),
                ),
              ),
            ),
            if (widget.section.fields.any((field) => field.name == 'status'))
              DropdownButton<String>(
                value: _status,
                items: const ['All', 'Active', 'Paused', 'Expired', 'Inactive']
                    .map(
                      (status) =>
                          DropdownMenuItem(value: status, child: Text(status)),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _status = value ?? 'All'),
              ),
            OutlinedButton.icon(
              onPressed: () => exportExcel(widget.store, widget.section),
              icon: const Icon(Icons.table_view),
              label: const Text('Excel'),
            ),
            OutlinedButton.icon(
              onPressed: () => exportPdf(widget.store, widget.section),
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: const Text('PDF'),
            ),
            if (widget.canManage)
              FilledButton.icon(
                onPressed: () => _edit(),
                icon: const Icon(Icons.add),
                label: Text(
                  'Add ${widget.section.name.substring(0, widget.section.name.length - 1)}',
                ),
              ),
          ],
        ),
      ),
      Expanded(
        child: FutureBuilder<List<Map<String, Object?>>>(
          future: widget.store.rows(widget.section.table, query: _query),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Text('Could not load records: ${snapshot.error}'),
              );
            }
            var records = snapshot.data ?? [];
            if (_status != 'All' &&
                widget.section.fields.any((field) => field.name == 'status')) {
              records = records
                  .where(
                    (row) =>
                        '${row['status']}'.toLowerCase() ==
                        _status.toLowerCase(),
                  )
                  .toList();
            }
            if (records.isEmpty) {
              return _EmptyState(
                'No ${widget.section.name.toLowerCase()} found. Add a record to get started.',
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              itemCount: records.length,
              itemBuilder: (context, index) {
                final record = records[index];
                final title =
                    '${record[widget.section.fields.first.name] ?? 'Untitled'}';
                final subtitle = widget.section.fields
                    .skip(1)
                    .map((field) {
                      final value = '${record[field.name] ?? ''}'.trim();
                      return value.isEmpty ? null : '${field.label}: $value';
                    })
                    .whereType<String>()
                    .take(3)
                    .join('  ·  ');
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFFE9F1FC),
                      child: Icon(widget.section.icon, color: _blue),
                    ),
                    title: Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      subtitle.isEmpty ? 'Record #${record['id']}' : subtitle,
                    ),
                    trailing: widget.canManage
                        ? Wrap(
                            spacing: 2,
                            children: [
                              IconButton(
                                tooltip: 'Edit',
                                onPressed: () => _edit(record: record),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              IconButton(
                                tooltip: 'Delete',
                                onPressed: () => _delete(record),
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                ),
                              ),
                            ],
                          )
                        : null,
                  ),
                );
              },
            );
          },
        ),
      ),
    ],
  );
}

class _RecordDialog extends StatefulWidget {
  const _RecordDialog({
    required this.section,
    required this.record,
    required this.store,
    required this.actor,
  });
  final SectionSpec section;
  final Map<String, Object?>? record;
  final GymStore store;
  final String actor;

  @override
  State<_RecordDialog> createState() => _RecordDialogState();
}

class _RecordDialogState extends State<_RecordDialog> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _controllers;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _controllers = {
      for (final field in widget.section.fields)
        field.name: TextEditingController(
          text: '${widget.record?[field.name] ?? ''}',
        ),
    };
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.store.save(
        widget.section,
        {for (final entry in _controllers.entries) entry.key: entry.value.text},
        id: widget.record?['id'] as int?,
        actor: widget.actor,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Save failed: $error')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      '${widget.record == null ? 'Add' : 'Edit'} ${widget.section.name.substring(0, widget.section.name.length - 1)}',
    ),
    content: SizedBox(
      width: 500,
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final field in widget.section.fields)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextFormField(
                    controller: _controllers[field.name],
                    maxLines:
                        field.name == 'description' ||
                            field.name == 'notes' ||
                            field.name == 'message'
                        ? 3
                        : 1,
                    decoration: InputDecoration(labelText: field.label),
                    validator: field.required
                        ? (value) => value == null || value.trim().isEmpty
                              ? 'Required'
                              : null
                        : null,
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: Text(_saving ? 'Saving…' : 'Save'),
      ),
    ],
  );
}

class AuditLogView extends StatelessWidget {
  const AuditLogView({required this.store, super.key});
  final GymStore store;

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<Map<String, Object?>>>(
        future: store.auditLogs(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final rows = snapshot.data!;
          if (rows.isEmpty) return const _EmptyState('Audit log is empty.');
          return ListView(
            padding: const EdgeInsets.all(20),
            children: rows
                .map(
                  (row) => Card(
                    child: ListTile(
                      leading: const Icon(Icons.history, color: _blue),
                      title: Text('${row['action']}: ${row['details']}'),
                      subtitle: Text('${row['actor']} · ${row['created_at']}'),
                    ),
                  ),
                )
                .toList(),
          );
        },
      );
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({required this.store, required this.actor, super.key});
  final GymStore store;
  final String actor;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      const Text(
        'Data management',
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 8),
      const Text(
        'Create a portable JSON backup or restore a previously exported backup. Restoring replaces current records.',
      ),
      const SizedBox(height: 16),
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          FilledButton.icon(
            onPressed: () => exportBackup(store),
            icon: const Icon(Icons.download),
            label: const Text('Download JSON backup'),
          ),
          OutlinedButton.icon(
            onPressed: () => restoreBackup(context, store, actor),
            icon: const Icon(Icons.upload_file),
            label: const Text('Restore JSON backup'),
          ),
        ],
      ),
      const SizedBox(height: 24),
      const Text(
        'User accounts',
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 8),
      const Text(
        'Add staff or administrator login accounts. Passwords are stored as SHA-256 digests.',
      ),
      const SizedBox(height: 10),
      _AccountsPanel(store: store, actor: actor),
    ],
  );
}

class _AccountsPanel extends StatefulWidget {
  const _AccountsPanel({required this.store, required this.actor});
  final GymStore store;
  final String actor;

  @override
  State<_AccountsPanel> createState() => _AccountsPanelState();
}

class _AccountsPanelState extends State<_AccountsPanel> {
  Future<void> _addAccount() async {
    final username = TextEditingController();
    final password = TextEditingController();
    var role = 'staff';
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add user account'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: username,
                  decoration: const InputDecoration(labelText: 'Username'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: password,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Password (8+ characters)',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: role,
                  decoration: const InputDecoration(labelText: 'Access role'),
                  items: const [
                    DropdownMenuItem(value: 'staff', child: Text('Staff')),
                    DropdownMenuItem(
                      value: 'admin',
                      child: Text('Administrator'),
                    ),
                  ],
                  onChanged: (value) =>
                      setDialogState(() => role = value ?? 'staff'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
    if (saved == true) {
      try {
        await widget.store.createUser(
          username: username.text,
          password: password.text,
          role: role,
          actor: widget.actor,
        );
        if (mounted) setState(() {});
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Account creation failed: $error')),
          );
        }
      }
    }
    username.dispose();
    password.dispose();
  }

  Future<void> _removeAccount(int id) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove account?'),
        content: const Text('This user will no longer be able to sign in.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (yes == true) {
      try {
        await widget.store.deleteUser(id, widget.actor);
        if (mounted) setState(() {});
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('$error')));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<Map<String, Object?>>>(
        future: widget.store.users(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const LinearProgressIndicator();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  onPressed: _addAccount,
                  icon: const Icon(Icons.person_add_alt),
                  label: const Text('Add account'),
                ),
              ),
              const SizedBox(height: 8),
              for (final user in snapshot.data!)
                Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.account_circle_outlined,
                      color: _blue,
                    ),
                    title: Text('${user['username']}'),
                    subtitle: Text('${user['role']}'),
                    trailing: user['username'] == 'admin'
                        ? const Text('Default')
                        : IconButton(
                            tooltip: 'Remove account',
                            onPressed: () => _removeAccount(user['id'] as int),
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                            ),
                          ),
                  ),
                ),
            ],
          );
        },
      );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.inbox_outlined, size: 48, color: Colors.black38),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black54),
          ),
        ],
      ),
    ),
  );
}

Future<void> exportPdf(GymStore store, SectionSpec section) async {
  final rows = await store.rows(section.table);
  final document = pw.Document();
  document.addPage(
    pw.MultiPage(
      build: (context) => [
        pw.Text(
          'KHEY RMAWAAYE GYM SYSTEM — ${section.name}',
          style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 12),
        if (rows.isEmpty)
          pw.Text('No records')
        else
          pw.TableHelper.fromTextArray(
            headers: ['ID', ...section.fields.map((field) => field.label)],
            data: rows
                .map(
                  (row) => [
                    '${row['id']}',
                    ...section.fields.map(
                      (field) => '${row[field.name] ?? ''}',
                    ),
                  ],
                )
                .toList(),
          ),
      ],
    ),
  );
  await FileSaver.instance.saveFile(
    name: '${section.table}_${DateTime.now().millisecondsSinceEpoch}',
    bytes: Uint8List.fromList(await document.save()),
    fileExtension: 'pdf',
    mimeType: MimeType.pdf,
  );
}

Future<void> exportExcel(GymStore store, SectionSpec section) async {
  final rows = await store.rows(section.table);
  final excel = xls.Excel.createExcel();
  final sheet = excel[section.name];
  sheet.appendRow([
    xls.TextCellValue('ID'),
    ...section.fields.map((field) => xls.TextCellValue(field.label)),
  ]);
  for (final row in rows) {
    sheet.appendRow([
      xls.TextCellValue('${row['id']}'),
      ...section.fields.map(
        (field) => xls.TextCellValue('${row[field.name] ?? ''}'),
      ),
    ]);
  }
  final bytes = excel.encode();
  if (bytes == null) throw StateError('Could not encode Excel file');
  await FileSaver.instance.saveFile(
    name: '${section.table}_${DateTime.now().millisecondsSinceEpoch}',
    bytes: Uint8List.fromList(bytes),
    fileExtension: 'xlsx',
    mimeType: MimeType.microsoftExcel,
  );
}

Future<void> exportBackup(GymStore store) async {
  final data = const JsonEncoder.withIndent('  ').convert(await store.backup());
  await FileSaver.instance.saveFile(
    name: 'khey_rmawaaye_backup_${DateTime.now().millisecondsSinceEpoch}',
    bytes: Uint8List.fromList(utf8.encode(data)),
    fileExtension: 'json',
    mimeType: MimeType.json,
  );
}

Future<void> restoreBackup(
  BuildContext context,
  GymStore store,
  String actor,
) async {
  final file = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: ['json'],
    withData: true,
  );
  if (file == null || file.files.single.bytes == null) return;
  if (!context.mounted) return;
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Replace all records?'),
      content: const Text(
        'Restoring this backup overwrites all data in this gym database.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Restore'),
        ),
      ],
    ),
  );
  if (yes != true || !context.mounted) return;
  try {
    final decoded = jsonDecode(utf8.decode(file.files.single.bytes!));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid backup file');
    }
    await store.restore(decoded, actor);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backup restored successfully.')),
      );
    }
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Restore failed: $error')));
    }
  }
}
