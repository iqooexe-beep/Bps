
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'core/database/app_database.dart';
import 'core/services/report_export.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ShopApp());
}

// ============================================================
// APP
// ============================================================

class ShopApp extends StatefulWidget {
  const ShopApp({super.key});

  @override
  State<ShopApp> createState() => _ShopAppState();
}

class _ShopAppState extends State<ShopApp> {
  StoreRecord? store;
  bool loading = true;
  bool bn = true;
  bool dark = true;

  @override
  void initState() {
    super.initState();
    loadApp();
  }

  Future<void> loadApp() async {
    final savedStore = await AppDatabase.instance.getStore();

    var language = true;
    var theme = true;

    if (savedStore != null) {
      language =
          (await AppDatabase.instance.setting(savedStore.id, 'language') ??
                  'bn') ==
              'bn';

      theme =
          (await AppDatabase.instance.setting(savedStore.id, 'theme') ??
                  'dark') ==
              'dark';
    }

    if (!mounted) return;

    setState(() {
      store = savedStore;
      bn = language;
      dark = theme;
      loading = false;
    });
  }

  Future<void> changeLanguage(bool value) async {
    if (store == null) return;

    await AppDatabase.instance.setSetting(
      store!.id,
      'language',
      value ? 'bn' : 'en',
    );

    if (!mounted) return;
    setState(() => bn = value);
  }

  Future<void> changeTheme(bool value) async {
    if (store == null) return;

    await AppDatabase.instance.setSetting(
      store!.id,
      'theme',
      value ? 'dark' : 'light',
    );

    if (!mounted) return;
    setState(() => dark = value);
  }

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF00C6D4);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Shop Management',
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: seed),
        scaffoldBackgroundColor: const Color(0xFFF3F6FA),
        cardTheme: CardThemeData(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
          surface: const Color(0xFF151A20),
        ),
        scaffoldBackgroundColor: const Color(0xFF0B0F14),
        cardTheme: CardThemeData(
          color: const Color(0xFF151A20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
      home: loading
          ? const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            )
          : store == null
              ? SetupScreen(
                  onDone: (value) {
                    setState(() => store = value);
                  },
                )
              : HomeShell(
                  store: store!,
                  bn: bn,
                  dark: dark,
                  onLanguage: changeLanguage,
                  onTheme: changeTheme,
                ),
    );
  }
}

// ============================================================
// STORE SETUP
// ============================================================

class SetupScreen extends StatefulWidget {
  const SetupScreen({
    super.key,
    required this.onDone,
  });

  final ValueChanged<StoreRecord> onDone;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final nameController = TextEditingController();
  final ownerController = TextEditingController();

  bool saving = false;

  @override
  void dispose() {
    nameController.dispose();
    ownerController.dispose();
    super.dispose();
  }

  Future<void> createStore() async {
    if (nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Store name is required')),
      );
      return;
    }

    setState(() => saving = true);

    try {
      final result = await AppDatabase.instance.createStore(
        nameController.text,
        ownerController.text,
      );

      if (!mounted) return;
      widget.onDone(result);
    } catch (e) {
      if (!mounted) return;

      setState(() => saving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(
                      Icons.storefront_rounded,
                      size: 58,
                      color: Color(0xFF00C6D4),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Set up your store',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Your store name and unique ID are permanent.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 26),
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Store name *',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: ownerController,
                      decoration: const InputDecoration(
                        labelText: 'Owner / Proprietor name (optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 22),
                    FilledButton(
                      onPressed: saving ? null : createStore,
                      child: Text(
                        saving ? 'Please wait...' : 'Create store',
                      ),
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
}

// ============================================================
// MAIN NAVIGATION
// ============================================================

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.store,
    required this.bn,
    required this.dark,
    required this.onLanguage,
    required this.onTheme,
  });

  final StoreRecord store;
  final bool bn;
  final bool dark;
  final ValueChanged<bool> onLanguage;
  final ValueChanged<bool> onTheme;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int index = 0;

  String label(String en, String bn) => widget.bn ? bn : en;

  @override
  Widget build(BuildContext context) {
    final titles = [
      label('Dashboard', 'ড্যাশবোর্ড'),
      label('New Deposit', 'নতুন জমা'),
      label('Customers', 'গ্রাহক'),
      label('Areas', 'এলাকা'),
      label('Reports', 'রিপোর্ট'),
      label('Settings', 'সেটিংস'),
    ];

    final pages = [
      DashboardPage(store: widget.store, bn: widget.bn),
      DepositPage(store: widget.store, bn: widget.bn),
      CustomersPage(store: widget.store, bn: widget.bn),
      AreasPage(store: widget.store, bn: widget.bn),
      ReportsPage(store: widget.store, bn: widget.bn),
      SettingsPage(
        store: widget.store,
        bn: widget.bn,
        dark: widget.dark,
        onLanguage: widget.onLanguage,
        onTheme: widget.onTheme,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[index]),
      ),
      drawer: NavigationDrawer(
        selectedIndex: index,
        onDestinationSelected: (value) {
          Navigator.pop(context);
          setState(() => index = value);
        },
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CircleAvatar(
                  radius: 26,
                  child: Icon(Icons.store),
                ),
                const SizedBox(height: 12),
                Text(
                  widget.store.name,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(
                  'Shop Management',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const Divider(),
          NavigationDrawerDestination(
            icon: const Icon(Icons.dashboard_outlined),
            label: Text(label('Dashboard', 'ড্যাশবোর্ড')),
          ),
          NavigationDrawerDestination(
            icon: const Icon(Icons.add_card),
            label: Text(label('Joma / Deposit', 'জমা')),
          ),
          NavigationDrawerDestination(
            icon: const Icon(Icons.people_outline),
            label: Text(label('Customers', 'গ্রাহক')),
          ),
          NavigationDrawerDestination(
            icon: const Icon(Icons.location_on_outlined),
            label: Text(label('Areas', 'এলাকা')),
          ),
          NavigationDrawerDestination(
            icon: const Icon(Icons.assessment_outlined),
            label: Text(label('Reports', 'রিপোর্ট')),
          ),
          NavigationDrawerDestination(
            icon: const Icon(Icons.settings_outlined),
            label: Text(label('Settings', 'সেটিংস')),
          ),
        ],
      ),
      body: IndexedStack(
        index: index,
        children: pages,
      ),
    );
  }
}

// ============================================================
// DASHBOARD
// ============================================================

class DashboardPage extends StatefulWidget {
  const DashboardPage({
    super.key,
    required this.store,
    required this.bn,
  });

  final StoreRecord store;
  final bool bn;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late Future<Map<String, Object?>> future;

  @override
  void initState() {
    super.initState();
    future = AppDatabase.instance.stats(widget.store.id);
  }

  Future<void> refresh() async {
    final result = AppDatabase.instance.stats(widget.store.id);
    setState(() => future = result);
    await result;
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            widget.store.name,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            DateFormat('EEEE, d MMMM yyyy').format(DateTime.now()),
          ),
          const SizedBox(height: 18),
          FutureBuilder<Map<String, Object?>>(
            future: future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              if (snapshot.hasError) {
                return Text('Error: ${snapshot.error}');
              }

              if (!snapshot.hasData) {
                return const SizedBox.shrink();
              }

              final data = snapshot.data!;

              return GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                childAspectRatio: 1.25,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                children: [
                  StatCard(
                    title: widget.bn ? 'মোট গ্রাহক' : 'Total customers',
                    value: '${data['customers']}',
                    icon: Icons.people,
                  ),
                  StatCard(
                    title: widget.bn ? 'আজকের জমা' : 'Today deposits',
                    value: money(data['today']),
                    icon: Icons.today,
                  ),
                  StatCard(
                    title: widget.bn ? 'মোট জমা' : 'Total deposits',
                    value: money(data['total']),
                    icon: Icons.account_balance_wallet,
                  ),
                  StatCard(
                    title: widget.bn ? 'মোট লেনদেন' : 'Transactions',
                    value: '${data['deposit_count']}',
                    icon: Icons.receipt_long,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          Card(
            child: ListTile(
              leading: const Icon(Icons.verified_user_outlined),
              title: Text(
                widget.bn ? 'স্টোর পরিচিতি' : 'Store identity',
              ),
              subtitle: SelectableText(widget.store.id),
              trailing: const Icon(Icons.lock_outline),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// REUSABLE STAT CARD
// ============================================================

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
  });

  final String title;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(
              icon,
              color: Theme.of(context).colorScheme.primary,
              size: 26,
            ),
            Text(title),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// MONEY FORMAT
// ============================================================

String money(Object? paisa) {
  final amount = (paisa as num?) ?? 0;
  return '৳${(amount / 100).toStringAsFixed(2)}';
}

// ============================================================
// DEPOSIT PAGE
// ============================================================

class DepositPage extends StatefulWidget {
  const DepositPage({
    super.key,
    required this.store,
    required this.bn,
  });

  final StoreRecord store;
  final bool bn;

  @override
  State<DepositPage> createState() => _DepositPageState();
}

class _DepositPageState extends State<DepositPage> {
  List<Map<String, Object?>> customers = [];
  List<Map<String, Object?>> deposits = [];

  String? selectedCustomer;

  final amountController = TextEditingController();
  final remarksController = TextEditingController();

  bool busy = false;

  String label(String en, String bn) => widget.bn ? bn : en;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    amountController.dispose();
    remarksController.dispose();
    super.dispose();
  }

  Future<void> load() async {
    final customerRows =
        await AppDatabase.instance.customers(widget.store.id);

    final depositRows =
        await AppDatabase.instance.deposits(widget.store.id);

    if (!mounted) return;

    setState(() {
      customers = customerRows;
      deposits = depositRows;

      if (selectedCustomer != null &&
          !customers.any((c) => c['id'] == selectedCustomer)) {
        selectedCustomer = null;
      }
    });
  }

  Future<void> saveDeposit() async {
    final amount = double.tryParse(amountController.text.trim());

    if (selectedCustomer == null || amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            label(
              'Choose a customer and enter a valid amount.',
              'গ্রাহক নির্বাচন করে সঠিক পরিমাণ লিখুন।',
            ),
          ),
        ),
      );
      return;
    }

    setState(() => busy = true);

    try {
      await AppDatabase.instance.addDeposit(
        widget.store.id,
        selectedCustomer!,
        amount,
        remarksController.text,
      );

      amountController.clear();
      remarksController.clear();

      await load();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(label('Deposit saved', 'জমা সংরক্ষিত হয়েছে')),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  Future<void> voidEntry(Map<String, Object?> deposit) async {
    final confirmed = await confirm(
      context,
      label(
        'Void this deposit? It will remain in the audit trail.',
        'এই জমা বাতিল করবেন? ইতিহাসে থাকবে।',
      ),
    );

    if (!confirmed) return;

    await AppDatabase.instance.voidDeposit(
      deposit['id'] as String,
    );

    await load();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  label('Record a deposit', 'জমা এন্ট্রি করুন'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: selectedCustomer,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: label(
                      'Select customer',
                      'গ্রাহক নির্বাচন করুন',
                    ),
                    border: const OutlineInputBorder(),
                  ),
                  items: customers.map((customer) {
                    return DropdownMenuItem<String>(
                      value: customer['id'] as String,
                      child: Text(customer['name'] as String),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() => selectedCustomer = value);
                  },
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () async {
                      await showCustomerDialog(
                        context,
                        widget.store.id,
                        widget.bn,
                      );
                      await load();
                    },
                    icon: const Icon(Icons.person_add_alt),
                    label: Text(label('Add customer', 'নতুন গ্রাহক')),
                  ),
                ),
                TextField(
                  controller: amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: label(
                      'Amount (৳)',
                      'টাকার পরিমাণ (৳)',
                    ),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: remarksController,
                  decoration: InputDecoration(
                    labelText: label(
                      'Remarks (optional)',
                      'মন্তব্য (ঐচ্ছিক)',
                    ),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: busy ? null : saveDeposit,
                  icon: const Icon(Icons.save),
                  label: Text(label('Save deposit', 'জমা সংরক্ষণ করুন')),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          label('Recent deposits', 'সাম্প্রতিক জমা'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        if (deposits.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(label('No deposits yet', 'এখনো কোনো জমা নেই')),
            ),
          ),
        ...deposits.map(
          (deposit) {
            final remarks = deposit['remarks'] as String? ?? '';
            final date = DateTime.parse(
              deposit['deposited_at'] as String,
            );

            return Card(
              child: ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.south_west),
                ),
                title: Text(
                  '${deposit['customer_name']} • ${money(deposit['amount_paisa'])}',
                ),
                subtitle: Text(
                  '${DateFormat('d MMM yyyy, hh:mm a').format(date)}'
                  '${remarks.isEmpty ? '' : '\n$remarks'}',
                ),
                isThreeLine: remarks.isNotEmpty,
                trailing: IconButton(
                  tooltip: label('Void entry', 'বাতিল'),
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => voidEntry(deposit),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

// ============================================================
// CONFIRM DIALOG
// ============================================================

Future<bool> confirm(
  BuildContext context,
  String message,
) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Confirm'),
          ),
        ],
      );
    },
  );

  return result ?? false;
}

// ============================================================
// ADD / EDIT CUSTOMER DIALOG
// ============================================================

Future<void> showCustomerDialog(
  BuildContext context,
  String storeId,
  bool bn, {
  Map<String, Object?>? existing,
}) async {
  final nameController = TextEditingController(
    text: existing?['name'] as String? ?? '',
  );

  final fatherController = TextEditingController(
    text: existing?['father_name'] as String? ?? '',
  );

  final villageController = TextEditingController(
    text: existing?['village'] as String? ?? '',
  );

  final phoneController = TextEditingController(
    text: existing?['phone'] as String? ?? '',
  );

  final notesController = TextEditingController(
    text: existing?['notes'] as String? ?? '',
  );

  final fields = <(String, TextEditingController)>[
    (bn ? 'নাম *' : 'Name *', nameController),
    (bn ? 'পিতার নাম' : 'Father name', fatherController),
    (bn ? 'গ্রাম' : 'Village', villageController),
    (bn ? 'মোবাইল' : 'Phone', phoneController),
    (bn ? 'মন্তব্য' : 'Notes', notesController),
  ];

  try {
    await showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(bn ? 'গ্রাহক তথ্য' : 'Customer details'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final field in fields)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextField(
                      controller: field.$2,
                      decoration: InputDecoration(
                        labelText: field.$1,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (nameController.text.trim().isEmpty) return;

                try {
                  await AppDatabase.instance.saveCustomer(
                    storeId,
                    id: existing?['id'] as String?,
                    name: nameController.text,
                    father: fatherController.text,
                    village: villageController.text,
                    phone: phoneController.text,
                    notes: notesController.text,
                  );

                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext);
                  }
                } catch (e) {
                  if (!dialogContext.mounted) return;

                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(content: Text('Error: $e')),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  } finally {
    nameController.dispose();
    fatherController.dispose();
    villageController.dispose();
    phoneController.dispose();
    notesController.dispose();
  }
}

// ============================================================
// CUSTOMERS PAGE
// ============================================================

class CustomersPage extends StatefulWidget {
  const CustomersPage({
    super.key,
    required this.store,
    required this.bn,
  });

  final StoreRecord store;
  final bool bn;

  @override
  State<CustomersPage> createState() => _CustomersPageState();
}

class _CustomersPageState extends State<CustomersPage> {
  final searchController = TextEditingController();

  List<Map<String, Object?>> rows = [];

  @override
  void initState() {
    super.initState();
    load();
    searchController.addListener(load);
  }

  @override
  void dispose() {
    searchController.removeListener(load);
    searchController.dispose();
    super.dispose();
  }

  Future<void> load() async {
    final result = await AppDatabase.instance.customers(
      widget.store.id,
      search: searchController.text,
    );

    if (!mounted) return;

    setState(() => rows = result);
  }

  Future<void> addCustomer() async {
    await showCustomerDialog(
      context,
      widget.store.id,
      widget.bn,
    );

    await load();
  }

  Future<void> editCustomer(Map<String, Object?> customer) async {
    await showCustomerDialog(
      context,
      widget.store.id,
      widget.bn,
      existing: customer,
    );

    await load();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: searchController,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: widget.bn
                        ? 'গ্রাহক খুঁজুন'
                        : 'Search customers',
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: addCustomer,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ),
        Expanded(
          child: rows.isEmpty
              ? Center(
                  child: Text(
                    widget.bn ? 'কোনো গ্রাহক নেই' : 'No customers yet',
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: rows.length,
                  itemBuilder: (context, index) {
                    final customer = rows[index];

                    final details = [
                      customer['father_name'],
                      customer['village'],
                      customer['phone'],
                    ]
                        .where(
                          (value) =>
                              value != null && value.toString().isNotEmpty,
                        )
                        .join(' • ');

                    return Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.person),
                        ),
                        title: Text(
                          customer['name'] as String,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(details),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(money(customer['total_paisa'])),
                            PopupMenuButton<String>(
                              onSelected: (value) {
                                if (value == 'edit') {
                                  editCustomer(customer);
                                } else if (value == 'history') {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => CustomerHistory(
                                        store: widget.store,
                                        customer: customer,
                                        bn: widget.bn,
                                      ),
                                    ),
                                  );
                                }
                              },
                              itemBuilder: (_) => [
                                const PopupMenuItem(
                                  value: 'history',
                                  child: Text('History'),
                                ),
                                const PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Edit'),
                                ),
                              ],
                              child: const Icon(Icons.more_vert),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

// ============================================================
// CUSTOMER HISTORY
// ============================================================

class CustomerHistory extends StatelessWidget {
  const CustomerHistory({
    super.key,
    required this.store,
    required this.customer,
    required this.bn,
  });

  final StoreRecord store;
  final Map<String, Object?> customer;
  final bool bn;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(customer['name'] as String),
      ),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: AppDatabase.instance.deposits(
          store.id,
          customerId: customer['id'] as String,
        ),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final deposits = snapshot.data ?? [];

          final total = deposits.fold<int>(
            0,
            (sum, deposit) =>
                sum + ((deposit['amount_paisa'] as num?)?.toInt() ?? 0),
          );

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                bn ? 'মোট জমা' : 'Total deposits',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                money(total),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 16),
              if (deposits.isEmpty)
                Center(
                  child: Text(
                    bn ? 'কোনো লেনদেন নেই' : 'No transactions',
                  ),
                ),
              ...deposits.map((deposit) {
                final date = DateTime.parse(
                  deposit['deposited_at'] as String,
                );

                return Card(
                  child: ListTile(
                    title: Text(money(deposit['amount_paisa'])),
                    subtitle: Text(
                      DateFormat('d MMM yyyy, hh:mm a').format(date),
                    ),
                    trailing: Text(
                      deposit['remarks'] as String? ?? '',
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}

// ============================================================
// AREAS PAGE
// ============================================================

class AreasPage extends StatefulWidget {
  const AreasPage({
    super.key,
    required this.store,
    required this.bn,
  });

  final StoreRecord store;
  final bool bn;

  @override
  State<AreasPage> createState() => _AreasPageState();
}

class _AreasPageState extends State<AreasPage> {
  List<Map<String, Object?>> rows = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final result = await AppDatabase.instance.areas(widget.store.id);

    if (!mounted) return;
    setState(() => rows = result);
  }

  Future<void> edit([Map<String, Object?>? area]) async {
    final controller = TextEditingController(
      text: area?['name'] as String? ?? '',
    );

    try {
      await showDialog(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(widget.bn ? 'এলাকার নাম' : 'Area name'),
            content: TextField(
              controller: controller,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  if (controller.text.trim().isEmpty) return;

                  try {
                    await AppDatabase.instance.saveArea(
                      widget.store.id,
                      controller.text,
                      id: area?['id'] as String?,
                    );

                    if (dialogContext.mounted) {
                      Navigator.pop(dialogContext);
                    }
                  } catch (e) {
                    if (!dialogContext.mounted) return;

                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      SnackBar(content: Text('Error: $e')),
                    );
                  }
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      );
    } finally {
      controller.dispose();
    }

    await load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        onPressed: () => edit(),
        child: const Icon(Icons.add),
      ),
      body: rows.isEmpty
          ? Center(
              child: Text(
                widget.bn ? 'এলাকা যোগ করুন' : 'Add your first area',
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(12),
              children: rows.map((area) {
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.location_on_outlined),
                    title: Text(area['name'] as String),
                    trailing: IconButton(
                      onPressed: () => edit(area),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  ),
                );
              }).toList(),
            ),
    );
  }
}

// ============================================================
// REPORTS PAGE
// ============================================================

class ReportsPage extends StatelessWidget {
  const ReportsPage({
    super.key,
    required this.store,
    required this.bn,
  });

  final StoreRecord store;
  final bool bn;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, Object?>>>(
      future: AppDatabase.instance.deposits(store.id),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final deposits = snapshot.data ?? [];

        final total = deposits.fold<int>(
          0,
          (sum, deposit) =>
              sum + ((deposit['amount_paisa'] as num?)?.toInt() ?? 0),
        );

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      store.name,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      bn ? 'জমার সারসংক্ষেপ' : 'Deposit summary',
                    ),
                    const SizedBox(height: 12),
                    Text(
                      bn ? 'মোট জমা' : 'Total deposits',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    Text(
                      money(total),
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${deposits.length} '
                      '${bn ? 'টি লেনদেন' : 'transactions'}',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              bn ? 'সাম্প্রতিক লেনদেন' : 'Transactions',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      try {
                        await ReportExport.sharePdf(
                          storeName: store.name,
                          owner: store.ownerName,
                          rows: deposits,
                          bangla: bn,
                        );
                      } catch (e) {
                        if (!context.mounted) return;

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('PDF error: $e')),
                        );
                      }
                    },
                    icon: const Icon(Icons.picture_as_pdf),
                    label: Text(bn ? 'PDF শেয়ার' : 'Share PDF'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      try {
                        await ReportExport.shareExcel(
                          storeName: store.name,
                          rows: deposits,
                        );
                      } catch (e) {
                        if (!context.mounted) return;

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Excel error: $e')),
                        );
                      }
                    },
                    icon: const Icon(Icons.table_chart),
                    label: const Text('Excel'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (deposits.isEmpty)
              Center(
                child: Text(
                  bn ? 'কোনো লেনদেন নেই' : 'No transactions yet',
                ),
              ),
            ...deposits.map((deposit) {
              final date = DateTime.parse(
                deposit['deposited_at'] as String,
              );

              return Card(
                child: ListTile(
                  title: Text(deposit['customer_name'] as String),
                  subtitle: Text(
                    DateFormat('d MMM yyyy').format(date),
                  ),
                  trailing: Text(money(deposit['amount_paisa'])),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}

// ============================================================
// SETTINGS PAGE
// ============================================================

class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.store,
    required this.bn,
    required this.dark,
    required this.onLanguage,
    required this.onTheme,
  });

  final StoreRecord store;
  final bool bn;
  final bool dark;
  final ValueChanged<bool> onLanguage;
  final ValueChanged<bool> onTheme;

  Future<void> updateOwner(BuildContext context) async {
    final controller = TextEditingController(
      text: store.ownerName,
    );

    try {
      await showDialog(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(
              bn ? 'মালিকের নাম' : 'Owner name',
            ),
            content: TextField(
              controller: controller,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  try {
                    await AppDatabase.instance.updateOwner(
                      store.id,
                      controller.text,
                    );

                    if (dialogContext.mounted) {
                      Navigator.pop(dialogContext);
                    }
                  } catch (e) {
                    if (!dialogContext.mounted) return;

                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      SnackBar(content: Text('Error: $e')),
                    );
                  }
                },
                child: const Text('Save'),
              ),
            ],
          );
        },
      );
    } finally {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            title: Text(store.name),
            subtitle: Text(
              store.ownerName.isEmpty
                  ? 'Owner not set'
                  : store.ownerName,
            ),
            leading: const Icon(Icons.storefront),
          ),
        ),
        Card(
          child: SwitchListTile(
            title: Text(
              bn ? 'বাংলা ভাষা' : 'Bangla language',
            ),
            subtitle: Text(
              bn ? 'বাংলা / English' : 'English / Bangla',
            ),
            value: bn,
            onChanged: onLanguage,
          ),
        ),
        Card(
          child: SwitchListTile(
            title: Text(
              bn ? 'ডার্ক থিম' : 'Dark theme',
            ),
            value: dark,
            onChanged: onTheme,
          ),
        ),
        Card(
          child: ListTile(
            title: Text(
              bn ? 'মালিকের নাম পরিবর্তন' : 'Update proprietor name',
            ),
            leading: const Icon(Icons.edit),
            onTap: () => updateOwner(context),
          ),
        ),
        Card(
          child: ListTile(
            title: Text(
              bn ? 'স্টোর আইডি' : 'Store ID',
            ),
            subtitle: SelectableText(store.id),
            leading: const Icon(Icons.fingerprint),
          ),
        ),
      ],
    );
  }
}
