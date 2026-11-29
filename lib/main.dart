import 'dart:async';
import 'package:flutter/material.dart';
import 'screens/welcome_screen.dart';
import 'services/firebase_service.dart';
import 'services/print_service.dart';
import 'services/storage_service.dart';
import 'widgets/app_logo.dart';
import 'widgets/billing_statement.dart';

// Dr. Arun's Clinic - Medicine Stock + Customer Billing with Firebase Firestore Integration

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Launch UI immediately so the web page renders without waiting for network/cloud services
  runApp(const ClinicApp());

  // Initialize Firebase & Firestore sync asynchronously in the background
  _initServices();
}

Future<void> _initServices() async {
  try {
    await FirebaseService.instance.initialize().timeout(
      const Duration(seconds: 3),
      onTimeout: () => false,
    );
  } catch (e) {
    debugPrint('Firebase init: $e');
  }

  try {
    await store.init();
  } catch (e) {
    debugPrint('Store init: $e');
  }
}

// ---------------- Models ----------------
class Medicine {
  final String? id;
  String name;
  double price;
  int stock;
  
  Medicine(this.name, this.price, this.stock, {this.id});

  factory Medicine.fromMap(Map<String, dynamic> map, {String? id}) {
    return Medicine(
      map['name']?.toString() ?? '',
      (map['price'] is num) ? (map['price'] as num).toDouble() : 0.0,
      (map['stock'] is num) ? (map['stock'] as num).toInt() : 0,
      id: id ?? map['id']?.toString(),
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'price': price,
        'stock': stock,
      };
}

class BillLine {
  final Medicine med;
  int qty;
  BillLine(this.med, this.qty);
  double get total => med.price * qty;

  Map<String, dynamic> toMap() => {
        'medName': med.name,
        'price': med.price,
        'qty': qty,
        'total': total,
      };
}

class Bill {
  final int no;
  final String customer;
  final List<BillLine> lines;
  final DateTime time;
  
  Bill(this.no, this.customer, this.lines, this.time);
  double get total => lines.fold<double>(0, (s, l) => s + l.total);

  Map<String, dynamic> toMap() => {
        'no': no,
        'customer': customer,
        'time': time.toIso8601String(),
        'total': total,
        'lines': lines.map((l) => l.toMap()).toList(),
      };
}

// ---------------- Store (app data & Firebase sync) ----------------
class ClinicStore extends ChangeNotifier {
  static const lowStockLimit = 10;

  final List<Medicine> _defaultMedicines = [
    Medicine('Paracetamol 500mg', 2.0, 100),
    Medicine('Amoxicillin 250mg', 8.5, 60),
    Medicine('Cetirizine 10mg', 3.0, 40),
    Medicine('Azithromycin 500mg', 22.0, 25),
    Medicine('Pantoprazole 40mg', 6.5, 50),
    Medicine('ORS Sachet', 12.0, 15),
    Medicine('Cough Syrup 100ml', 55.0, 12),
  ];

  late List<Medicine> medicines = List.from(_defaultMedicines);
  final List<BillLine> cart = [];
  final List<Bill> bills = [];
  int _billNo = 1001;
  StreamSubscription? _medSub;
  StreamSubscription? _billSub;

  Future<void> init() async {
    // 1. First load from permanent LocalStorage (ensuring all user edits & bills persist)
    await StorageService.init();
    final localMeds = await StorageService.loadMedicines();
    if (localMeds != null && localMeds.isNotEmpty) {
      medicines = localMeds.map((m) => Medicine.fromMap(m)).toList();
    } else {
      medicines = List.from(_defaultMedicines);
      await _persistMeds();
    }

    final localBills = await StorageService.loadBills();
    if (localBills != null && localBills.isNotEmpty) {
      bills.clear();
      for (final b in localBills) {
        final lines = <BillLine>[];
        if (b['lines'] is List) {
          for (final item in b['lines']) {
            lines.add(BillLine(
              Medicine(item['medName']?.toString() ?? '',
                  (item['price'] as num?)?.toDouble() ?? 0.0, 0),
              (item['qty'] as num?)?.toInt() ?? 1,
            ));
          }
        }
        DateTime dt = DateTime.now();
        if (b['time'] != null) {
          try {
            dt = DateTime.parse(b['time'].toString());
          } catch (_) {}
        }
        bills.add(Bill(
          (b['no'] as num?)?.toInt() ?? _billNo++,
          b['customer']?.toString() ?? 'Walk-in',
          lines,
          dt,
        ));
      }
    }

    final lastNo = await StorageService.loadLastBillNo();
    if (lastNo != null && lastNo >= _billNo) {
      _billNo = lastNo + 1;
    }
    notifyListeners();

    // 2. Also sync with Firebase Firestore if configured
    final fb = FirebaseService.instance;
    if (fb.isInitialized) {
      // Seed initial medicines to Firestore if cloud database is empty
      await fb.seedInitialDataIfEmpty(
        medicines.map((m) => m.toMap()).toList(),
      );

      // Listen to Firestore real-time medicine updates
      _medSub = fb.getMedicinesStream().listen((dataList) {
        if (dataList.isNotEmpty) {
          medicines = dataList
              .map((map) => Medicine.fromMap(map, id: map['id']?.toString()))
              .toList();
          _persistMeds();
          notifyListeners();
        }
      });

      // Listen to Firestore real-time bills updates
      _billSub = fb.getBillsStream().listen((bList) {
        if (bList.isNotEmpty) {
          bills.clear();
          for (final b in bList) {
            final lines = <BillLine>[];
            if (b['lines'] is List) {
              for (final item in b['lines']) {
                lines.add(BillLine(
                  Medicine(item['medName']?.toString() ?? '',
                      (item['price'] as num?)?.toDouble() ?? 0.0, 0),
                  (item['qty'] as num?)?.toInt() ?? 1,
                ));
              }
            }
            DateTime dt = DateTime.now();
            if (b['time'] != null) {
              try {
                dt = (b['time'] is DateTime)
                    ? b['time']
                    : (b['time'].toDate != null)
                        ? b['time'].toDate()
                        : DateTime.parse(b['time'].toString());
              } catch (_) {}
            }
            bills.add(Bill(
              (b['no'] as num?)?.toInt() ?? _billNo++,
              b['customer']?.toString() ?? 'Walk-in',
              lines,
              dt,
            ));
          }
          _persistBills();
          notifyListeners();
        }
      });
    }
  }

  Future<void> _persistMeds() async {
    await StorageService.saveMedicines(medicines.map((m) => m.toMap()).toList());
  }

  Future<void> _persistBills() async {
    await StorageService.saveBills(
      bills.map((b) => b.toMap()).toList(),
      _billNo,
    );
  }

  @override
  void dispose() {
    _medSub?.cancel();
    _billSub?.cancel();
    super.dispose();
  }

  int inCart(Medicine m) =>
      cart.where((l) => l.med.name == m.name).fold<int>(0, (s, l) => s + l.qty);

  // returns error text, or null if added
  String? addToCart(Medicine m, int qty) {
    if (qty <= 0) return 'Enter quantity';
    if (inCart(m) + qty > m.stock) {
      return 'Only ${m.stock - inCart(m)} left in stock';
    }
    final i = cart.indexWhere((l) => l.med.name == m.name);
    if (i >= 0) {
      cart[i].qty += qty;
    } else {
      cart.add(BillLine(m, qty));
    }
    notifyListeners();
    return null;
  }

  void removeFromCart(BillLine l) {
    cart.remove(l);
    notifyListeners();
  }

  void clearCart() {
    cart.clear();
    notifyListeners();
  }

  double get cartTotal => cart.fold<double>(0, (s, l) => s + l.total);

  // generate bill + reduce stock + sync to Firebase
  Bill? checkout(String customer) {
    if (cart.isEmpty) return null;
    final lines = cart.map((l) => BillLine(l.med, l.qty)).toList();
    for (final l in lines) {
      l.med.stock -= l.qty;
      // Sync reduced stock to Firestore
      FirebaseService.instance.updateMedicineStock(l.med.name, l.med.stock);
    }
    final bill = Bill(_billNo++, customer.isEmpty ? 'Walk-in' : customer,
        lines, DateTime.now());
    bills.insert(0, bill);
    cart.clear();
    _persistMeds();
    _persistBills();
    notifyListeners();

    // Persist bill to Firebase
    FirebaseService.instance.saveBill(
      billNo: bill.no,
      customer: bill.customer,
      total: bill.total,
      time: bill.time,
      lines: bill.lines.map((l) => l.toMap()).toList(),
    );

    return bill;
  }

  void restock(Medicine m, int qty) {
    m.stock += qty;
    _persistMeds();
    notifyListeners();
    // Sync stock increase to Firestore
    FirebaseService.instance.updateMedicineStock(m.name, m.stock);
  }

  void addMedicine(String name, double price, int stock) {
    final newMed = Medicine(name, price, stock);
    medicines.add(newMed);
    _persistMeds();
    notifyListeners();
    // Add new medicine document in Firestore
    FirebaseService.instance.addMedicine(
      name: name,
      price: price,
      stock: stock,
    );
  }

  void updateMedicine(Medicine m, {String? newName, double? newPrice, int? newStock}) {
    final oldName = m.name;
    if (newName != null && newName.trim().isNotEmpty) {
      m.name = newName.trim();
    }
    if (newPrice != null && newPrice >= 0) {
      m.price = newPrice;
    }
    if (newStock != null && newStock >= 0) {
      m.stock = newStock;
    }
    _persistMeds();
    notifyListeners();
    FirebaseService.instance.updateMedicineDetails(
      id: m.id,
      oldName: oldName,
      name: m.name,
      price: m.price,
      stock: m.stock,
    );
  }

  void deleteMedicine(Medicine m) {
    medicines.remove(m);
    _persistMeds();
    notifyListeners();
    FirebaseService.instance.deleteMedicine(id: m.id, name: m.name);
  }
}

final store = ClinicStore();

// ---------------- App ----------------
class ClinicApp extends StatelessWidget {
  const ClinicApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: "Dr. Arun's Clinic",
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorSchemeSeed: const Color(0xFF006A6A),
          useMaterial3: true,
          scaffoldBackgroundColor: const Color(0xFFF8FAF9),
        ),
        home: const WelcomeScreen(),
      );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  // Set tab = 0 for Billing (Pharmacy Counter) as front page, or 1 for Stock
  int tab = 0;

  void _showFirebaseDialog(BuildContext context) {
    final isOnline = FirebaseService.instance.isConnected.value;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            AppLogo(size: 36, borderRadius: 8),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                "Dr. Arun's Clinic",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isOnline ? Icons.cloud_done : Icons.cloud_queue,
                  color: isOnline ? Colors.teal : Colors.orange,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isOnline
                        ? "Firebase Firestore Connected"
                        : "Local Mode / Offline Fallback",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isOnline ? Colors.teal : Colors.orange.shade800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              isOnline
                  ? "Medicine stock and customer bills are synchronizing in real time with Cloud Firestore."
                  : "Currently running in safe local mode. Changes will be saved locally. To connect your Firebase project, update 'lib/firebase_options.dart'.",
              style: const TextStyle(fontSize: 13),
            ),
            const Divider(height: 24),
            const Text(
              "Configuration Details:",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(height: 4),
            const Text("• Project ID: dr-arun-clinic",
                style: TextStyle(fontSize: 12, color: Colors.black87)),
            const Text("• Collections: 'medicines', 'bills'",
                style: TextStyle(fontSize: 12, color: Colors.black87)),
            const Text("• App Logo: assets/icon/app_logo.png",
                style: TextStyle(fontSize: 12, color: Colors.black87)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      BillingPage(onBilled: () => setState(() => tab = 2)),
      const StockPage(),
      const HistoryPage(),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        leading: const Padding(
          padding: EdgeInsets.all(8.0),
          child: AppLogo(size: 38, borderRadius: 10),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Dr. Arun's Child Health Clinic",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            ValueListenableBuilder<bool>(
              valueListenable: FirebaseService.instance.isConnected,
              builder: (context, connected, _) => Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: connected ? Colors.greenAccent : Colors.orangeAccent,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    connected ? 'Firebase Firestore Synced' : 'Local / Offline Mode',
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        actions: [
          IconButton(
            icon: const Icon(Icons.cloud_sync_outlined),
            tooltip: 'Firebase Connection Status',
            onPressed: () => _showFirebaseDialog(context),
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'About Dr. Arun Clinic',
            onPressed: () => _showFirebaseDialog(context),
          ),
        ],
      ),
      body: pages[tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'Billing Counter'),
          NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2),
              label: 'Stock'),
          NavigationDestination(
              icon: Icon(Icons.history_outlined),
              selectedIcon: Icon(Icons.history),
              label: 'Bills'),
        ],
      ),
    );
  }
}

// ---------------- Stock page ----------------
class StockPage extends StatelessWidget {
  const StockPage({super.key});

  void _restock(BuildContext context, Medicine m) {
    final c = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Add stock: ${m.name}'),
        content: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Quantity received'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final q = int.tryParse(c.text) ?? 0;
              if (q > 0) store.restock(m, q);
              Navigator.pop(context);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _newMedicine(BuildContext context) {
    final n = TextEditingController();
    final p = TextEditingController();
    final s = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('New medicine'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
              controller: n,
              decoration: const InputDecoration(labelText: 'Name')),
          TextField(
              controller: p,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Price (₹)')),
          TextField(
              controller: s,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Opening stock')),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final price = double.tryParse(p.text) ?? 0;
              final stock = int.tryParse(s.text) ?? 0;
              if (n.text.trim().isNotEmpty && price > 0) {
                store.addMedicine(n.text.trim(), price, stock);
              }
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _editMedicine(BuildContext context, Medicine m) {
    final nameCtrl = TextEditingController(text: m.name);
    final priceCtrl = TextEditingController(text: m.price.toStringAsFixed(2));
    final stockCtrl = TextEditingController(text: m.stock.toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.edit_note, color: Color(0xFF006A6A)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Edit: ${m.name}',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Medicine Name',
                  prefixIcon: Icon(Icons.medication_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: priceCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Price per unit (₹)',
                  prefixIcon: Icon(Icons.currency_rupee),
                  border: OutlineInputBorder(),
                  helperText: 'Update the price of this medicine',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: stockCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Current Stock',
                  prefixIcon: Icon(Icons.inventory_2_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            icon: const Icon(Icons.delete_outline, size: 18),
            label: const Text('Delete'),
            onPressed: () {
              Navigator.pop(ctx);
              _confirmDelete(context, m);
            },
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF006A6A)),
            icon: const Icon(Icons.check, size: 18),
            label: const Text('Save Changes'),
            onPressed: () {
              final newName = nameCtrl.text.trim();
              final newPrice = double.tryParse(priceCtrl.text.trim());
              final newStock = int.tryParse(stockCtrl.text.trim());

              if (newName.isNotEmpty && newPrice != null && newPrice >= 0) {
                store.updateMedicine(
                  m,
                  newName: newName,
                  newPrice: newPrice,
                  newStock: newStock,
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Updated price for $newName to ₹${newPrice.toStringAsFixed(2)}'),
                    backgroundColor: const Color(0xFF006A6A),
                  ),
                );
              }
              Navigator.pop(ctx);
            },
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, Medicine m) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Medicine?'),
        content: Text('Are you sure you want to remove "${m.name}" from inventory?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              store.deleteMedicine(m);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Removed "${m.name}" from inventory'),
                  backgroundColor: Colors.red.shade700,
                ),
              );
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _newMedicine(context),
        icon: const Icon(Icons.add),
        label: const Text('Medicine'),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final low = store.medicines
              .where((m) => m.stock <= ClinicStore.lowStockLimit)
              .length;
          return ListView(
            padding: const EdgeInsets.only(bottom: 90),
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  _summary('Items', '${store.medicines.length}', Colors.teal),
                  const SizedBox(width: 8),
                  _summary('Low stock', '$low', Colors.red),
                ]),
              ),
              for (final m in store.medicines)
                Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(color: Colors.grey.shade200),
                  ),
                  child: ListTile(
                    onTap: () => _editMedicine(context, m),
                    title: Text(m.name,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text('₹${m.price.toStringAsFixed(2)} each',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF006A6A))),
                          const SizedBox(width: 10),
                          InkWell(
                            onTap: () => _editMedicine(context, m),
                            borderRadius: BorderRadius.circular(4),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.teal.shade50,
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: Colors.teal.shade200),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.edit, size: 12, color: Colors.teal),
                                  SizedBox(width: 3),
                                  Text(
                                    'Change price',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.teal,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      Chip(
                        label: Text('${m.stock}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: m.stock <= ClinicStore.lowStockLimit
                                  ? Colors.red.shade900
                                  : Colors.green.shade900,
                            )),
                        backgroundColor: m.stock <= ClinicStore.lowStockLimit
                            ? Colors.red.shade100
                            : Colors.green.shade100,
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_box_outlined),
                        tooltip: 'Add stock',
                        onPressed: () => _restock(context, m),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, color: Colors.teal),
                        tooltip: 'Edit price & details',
                        onPressed: () => _editMedicine(context, m),
                      ),
                    ]),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _summary(String label, String value, Color color) => Expanded(
        child: Card(
          color: color.withAlpha(20),
          elevation: 0,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: color.withAlpha(75)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(children: [
              Text(value,
                  style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: color)),
              Text(label, style: TextStyle(color: color.withAlpha(230))),
            ]),
          ),
        ),
      );
}

// ---------------- Billing page (Pharmacy POS Billing Counter) ----------------
class BillingPage extends StatefulWidget {
  final VoidCallback onBilled;
  const BillingPage({super.key, required this.onBilled});
  @override
  State<BillingPage> createState() => _BillingPageState();
}

class _BillingPageState extends State<BillingPage> {
  final customerCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final doctorCtrl = TextEditingController(text: 'Dr. D. Arun Prasanth, MBBS, MD');
  final qtyCtrl = TextEditingController(text: '1');
  
  Medicine? selectedMed;
  String paymentMode = 'Cash';
  double discountPercent = 0.0;
  bool isPrinting = false;

  @override
  void dispose() {
    customerCtrl.dispose();
    phoneCtrl.dispose();
    doctorCtrl.dispose();
    qtyCtrl.dispose();
    super.dispose();
  }

  void _msg(String t, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(t),
        backgroundColor: isError ? Colors.red.shade700 : const Color(0xFF006A6A),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _addItem() {
    if (selectedMed == null) {
      _msg('Please select a medicine first', isError: true);
      return;
    }
    final q = int.tryParse(qtyCtrl.text.trim()) ?? 0;
    if (q <= 0) {
      _msg('Please enter a valid quantity (> 0)', isError: true);
      return;
    }
    final err = store.addToCart(selectedMed!, q);
    if (err != null) {
      _msg(err, isError: true);
    } else {
      qtyCtrl.text = '1';
      setState(() {
        selectedMed = null;
      });
      _msg('Added to pharmacy bill');
    }
  }

  void _generateAndPrint() {
    if (store.cart.isEmpty) {
      _msg('Please add medicines to bill first', isError: true);
      return;
    }
    final custName = customerCtrl.text.trim().isEmpty ? 'Walk-in Patient' : customerCtrl.text.trim();
    final bill = store.checkout(custName);
    if (bill == null) {
      _msg('Could not finalize bill', isError: true);
      return;
    }

    final billLines = List<BillLine>.from(bill.lines);
    final billTotal = bill.total;
    final billNo = bill.no;
    final patient = bill.customer;
    final doctor = doctorCtrl.text.trim();
    final phone = phoneCtrl.text.trim();
    final mode = paymentMode;

    customerCtrl.clear();
    phoneCtrl.clear();

    // 1. Immediately trigger the neat browser print receipt
    PrintService.printReceipt(
      billNo: billNo,
      patientName: patient,
      patientPhone: phone,
      doctorName: doctor.isEmpty ? 'Dr. D. Arun Prasanth, MBBS, MD' : doctor,
      time: bill.time,
      lines: billLines,
      total: billTotal,
      paymentMode: mode,
    );
    
    // 2. Also show on-screen statement dialog
    showBillingStatementDialog(
      context: context,
      billNo: billNo,
      customer: patient,
      time: bill.time,
      total: billTotal,
      lines: billLines,
      onDone: () => widget.onBilled(),
    );
  }

  void _clearBill() {
    if (store.cart.isEmpty) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Active Bill?'),
        content: const Text('Are you sure you want to discard all items in this bill?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              store.clearCart();
              Navigator.pop(ctx);
              _msg('Bill cleared');
            },
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDesktop = MediaQuery.of(context).size.width >= 850;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final subtotal = store.cartTotal;
        final discountAmount = (subtotal * discountPercent) / 100.0;
        final grandTotal = subtotal - discountAmount;

        final billHeaderCard = Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.teal.shade200, width: 1.2),
          ),
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppLogo(size: 48, borderRadius: 10),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Dr. ARUN'S CHILD HEALTH CLINIC",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                              color: Color(0xFF0D47A1),
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            "Dr. D. ARUN PRASANTH  M.B.B.S., M.D (PAED).,",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0277BD),
                            ),
                          ),
                          Text(
                            "Consultant Pediatrician & Neonatologist • Reg No: 117183",
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Colors.grey.shade800),
                          ),
                          Text(
                            "3/26, Nesavalar Colony (West), 3rd Cross, Nawab Thottam, Woraiyur, Trichy - 620003 • Ph: 0431-3568559",
                            style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        border: Border.all(color: Colors.blue.shade200),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text(
                            'PHARMACY CASH MEMO',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0D47A1),
                            ),
                          ),
                          Text(
                            'Inv #${store.bills.isEmpty ? 1001 : store.bills.last.no + 1}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0277BD),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),
                // Patient & Prescription Details
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    SizedBox(
                      width: isDesktop ? 220 : double.infinity,
                      child: TextField(
                        controller: customerCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Patient Name',
                          hintText: 'e.g. Rajesh Kumar',
                          prefixIcon: Icon(Icons.person, size: 20),
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: isDesktop ? 160 : double.infinity,
                      child: TextField(
                        controller: phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Contact / Mobile',
                          hintText: '10-digit number',
                          prefixIcon: Icon(Icons.phone, size: 20),
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: isDesktop ? 220 : double.infinity,
                      child: TextField(
                        controller: doctorCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Prescribing Doctor',
                          prefixIcon: Icon(Icons.medical_services, size: 20),
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );

        final medicineInputCard = Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.grey.shade300),
          ),
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.add_shopping_cart, color: Color(0xFF006A6A), size: 20),
                    const SizedBox(width: 8),
                    const Text(
                      'Dispense Medicine (Add Line Item)',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const Spacer(),
                    Text(
                      'Available: ${store.medicines.length} drugs',
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 600;
                    return Flex(
                      direction: wide ? Axis.horizontal : Axis.vertical,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: wide ? 4 : 0,
                          child: DropdownButtonFormField<Medicine>(
                            value: selectedMed,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Select Medicine / Tablet / Syrup',
                              prefixIcon: Icon(Icons.medication),
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                            items: [
                              for (final m in store.medicines)
                                DropdownMenuItem(
                                  value: m,
                                  enabled: m.stock > 0,
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          m.name,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            color: m.stock <= 0 ? Colors.grey : Colors.black87,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '₹${m.price.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF006A6A),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: m.stock <= ClinicStore.lowStockLimit
                                              ? Colors.red.shade50
                                              : Colors.green.shade50,
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          'Stock: ${m.stock}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: m.stock <= ClinicStore.lowStockLimit
                                                ? Colors.red.shade800
                                                : Colors.green.shade800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                            onChanged: (m) => setState(() => selectedMed = m),
                          ),
                        ),
                        if (!wide) const SizedBox(height: 10),
                        if (wide) const SizedBox(width: 10),
                        SizedBox(
                          width: wide ? 100 : double.infinity,
                          child: TextField(
                            controller: qtyCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Qty',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        if (!wide) const SizedBox(height: 10),
                        if (wide) const SizedBox(width: 10),
                        SizedBox(
                          width: wide ? null : double.infinity,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF006A6A),
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                            ),
                            onPressed: _addItem,
                            icon: const Icon(Icons.add),
                            label: const Text('Add to Bill'),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        );

        final itemsTableCard = Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.grey.shade300),
          ),
          color: Colors.white,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.teal.shade50.withOpacity(0.6),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                  border: Border(bottom: BorderSide(color: Colors.teal.shade100)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.table_chart_outlined, size: 18, color: Color(0xFF004D40)),
                    const SizedBox(width: 8),
                    const Text(
                      'PHARMACY BILL ITEMS',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: Color(0xFF004D40),
                        letterSpacing: 0.5,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${store.cart.length} item(s)',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.teal),
                    ),
                    if (store.cart.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      TextButton.icon(
                        onPressed: _clearBill,
                        icon: const Icon(Icons.clear_all, size: 16, color: Colors.red),
                        label: const Text('Discard', style: TextStyle(color: Colors.red, fontSize: 12)),
                      ),
                    ],
                  ],
                ),
              ),
              if (store.cart.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40, horizontal: 16),
                  child: Column(
                    children: [
                      Icon(Icons.receipt_outlined, size: 48, color: Colors.grey),
                      SizedBox(height: 10),
                      Text(
                        'No medicines added to this bill yet',
                        style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w600),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Select a medicine and quantity above to populate the pharmacy cash invoice.',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columnSpacing: 18,
                    headingRowHeight: 38,
                    dataRowMinHeight: 44,
                    dataRowMaxHeight: 52,
                    headingRowColor: WidgetStateProperty.all(Colors.grey.shade50),
                    columns: const [
                      DataColumn(label: Text('#', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                      DataColumn(label: Text('Particulars / Medicine', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                      DataColumn(label: Text('Rate (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)), numeric: true),
                      DataColumn(label: Text('Qty', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)), numeric: true),
                      DataColumn(label: Text('Amount (₹)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)), numeric: true),
                      DataColumn(label: Text('Action', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                    ],
                    rows: [
                      for (int i = 0; i < store.cart.length; i++)
                        DataRow(
                          cells: [
                            DataCell(Text('${i + 1}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                            DataCell(
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.medication_liquid, size: 16, color: Color(0xFF006A6A)),
                                  const SizedBox(width: 8),
                                  Text(
                                    store.cart[i].med.name,
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                            DataCell(Text('₹${store.cart[i].med.price.toStringAsFixed(2)}', style: const TextStyle(fontSize: 13))),
                            DataCell(
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.remove_circle_outline, size: 18, color: Colors.grey),
                                    onPressed: () {
                                      if (store.cart[i].qty > 1) {
                                        setState(() => store.cart[i].qty--);
                                        store.notifyListeners();
                                      } else {
                                        store.removeFromCart(store.cart[i]);
                                      }
                                    },
                                  ),
                                  Text('${store.cart[i].qty}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle_outline, size: 18, color: Colors.teal),
                                    onPressed: () {
                                      if (store.cart[i].qty < store.cart[i].med.stock) {
                                        setState(() => store.cart[i].qty++);
                                        store.notifyListeners();
                                      } else {
                                        _msg('Cannot exceed stock (${store.cart[i].med.stock})', isError: true);
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                            DataCell(
                              Text(
                                '₹${store.cart[i].total.toStringAsFixed(2)}',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF004D40)),
                              ),
                            ),
                            DataCell(
                              IconButton(
                                icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                                tooltip: 'Remove',
                                onPressed: () => store.removeFromCart(store.cart[i]),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );

        final billSummaryCard = Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.teal.shade200, width: 1.2),
          ),
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(Icons.receipt_long, color: Color(0xFF006A6A), size: 20),
                    const SizedBox(width: 8),
                    const Text(
                      'Bill Summary & Checkout',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ],
                ),
                const Divider(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Subtotal:', style: TextStyle(color: Colors.black87, fontSize: 13)),
                    Text('₹${subtotal.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('GST (0% Life-saving):', style: TextStyle(color: Colors.black87, fontSize: 13)),
                    const Text('₹0.00', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Discount:', style: TextStyle(color: Colors.black87, fontSize: 13)),
                    Text('- ₹${discountAmount.toStringAsFixed(2)}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w600, fontSize: 13)),
                  ],
                ),
                const Divider(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'NET PAYABLE:',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF004D40)),
                    ),
                    Text(
                      '₹${grandTotal.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 22,
                        color: Color(0xFF006A6A),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Payment Mode Selection
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Row(
                    children: [
                      const Text('Payment:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      const SizedBox(width: 10),
                      for (final mode in ['Cash', 'UPI', 'Card'])
                        Padding(
                          padding: const EdgeInsets.only(right: 6.0),
                          child: ChoiceChip(
                            label: Text(mode, style: const TextStyle(fontSize: 11)),
                            selected: paymentMode == mode,
                            onSelected: (val) {
                              if (val) setState(() => paymentMode = mode);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF006A6A),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: store.cart.isEmpty ? null : _generateAndPrint,
                  icon: const Icon(Icons.print, size: 20),
                  label: const Text(
                    'GENERATE & PRINT BILL',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, letterSpacing: 0.5),
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: store.cart.isEmpty ? null : () {
                    final custName = customerCtrl.text.trim().isEmpty ? 'Walk-in Patient' : customerCtrl.text.trim();
                    final bill = store.checkout(custName);
                    if (bill != null) {
                      customerCtrl.clear();
                      phoneCtrl.clear();
                      _msg('Bill #${bill.no} saved & synced to Firebase Firestore');
                      widget.onBilled();
                    }
                  },
                  icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                  label: const Text('Quick Checkout & Cloud Sync', style: TextStyle(fontSize: 13)),
                ),
              ],
            ),
          ),
        );

        return Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                billHeaderCard,
                const SizedBox(height: 12),
                medicineInputCard,
                const SizedBox(height: 12),
                if (isDesktop)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: itemsTableCard),
                      const SizedBox(width: 12),
                      Expanded(flex: 2, child: billSummaryCard),
                    ],
                  )
                else ...[
                  itemsTableCard,
                  const SizedBox(height: 12),
                  billSummaryCard,
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

// ---------------- Bill view + history ----------------
class BillView extends StatelessWidget {
  final Bill bill;
  const BillView({super.key, required this.bill});

  @override
  Widget build(BuildContext context) {
    return BillingStatement(
      billNo: bill.no,
      customer: bill.customer,
      time: bill.time,
      total: bill.total,
      lines: bill.lines,
      isDialogMode: true,
    );
  }
}

// ---------------- Sales Analytics & Bills History Page ----------------
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  // 0 = All Bills, 1 = Day-wise Sales, 2 = Month-wise Sales
  int viewMode = 1;

  final List<String> monthNames = [
    '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final now = DateTime.now();

        // 1. Calculate Today's Sales
        final todayBills = store.bills.where((b) =>
            b.time.year == now.year &&
            b.time.month == now.month &&
            b.time.day == now.day).toList();
        final todayTotal = todayBills.fold<double>(0, (s, b) => s + b.total);

        // 2. Calculate This Month's Sales
        final monthBills = store.bills.where((b) =>
            b.time.year == now.year &&
            b.time.month == now.month).toList();
        final thisMonthTotal = monthBills.fold<double>(0, (s, b) => s + b.total);

        // 3. Overall Lifetime Sales
        final allTimeTotal = store.bills.fold<double>(0, (s, b) => s + b.total);

        // 4. Group by Day (Key: YYYY-MM-DD)
        final Map<String, List<Bill>> dayGroups = {};
        for (final b in store.bills) {
          final key =
              '${b.time.year}-${b.time.month.toString().padLeft(2, '0')}-${b.time.day.toString().padLeft(2, '0')}';
          dayGroups.putIfAbsent(key, () => []).add(b);
        }
        final sortedDays = dayGroups.keys.toList()..sort((a, b) => b.compareTo(a));

        // 5. Group by Month (Key: YYYY-MM)
        final Map<String, List<Bill>> monthGroups = {};
        for (final b in store.bills) {
          final key = '${b.time.year}-${b.time.month.toString().padLeft(2, '0')}';
          monthGroups.putIfAbsent(key, () => []).add(b);
        }
        final sortedMonths = monthGroups.keys.toList()..sort((a, b) => b.compareTo(a));

        return Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              // Top Sales Analytics KPI Cards
              Row(
                children: [
                  _statCard(
                    title: "Today's Sale",
                    amount: todayTotal,
                    subtitle: '${todayBills.length} bill(s)',
                    color: const Color(0xFF006A6A),
                    icon: Icons.today,
                  ),
                  const SizedBox(width: 8),
                  _statCard(
                    title: "${monthNames[now.month]} Sale",
                    amount: thisMonthTotal,
                    subtitle: '${monthBills.length} bill(s)',
                    color: const Color(0xFF0D47A1),
                    icon: Icons.calendar_month,
                  ),
                  const SizedBox(width: 8),
                  _statCard(
                    title: "Total Revenue",
                    amount: allTimeTotal,
                    subtitle: '${store.bills.length} bills',
                    color: const Color(0xFF2E7D32),
                    icon: Icons.account_balance_wallet,
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // View Selector Tabs: [Day-wise Sales | Month-wise Sales | All Invoices]
              Container(
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: [
                    _tabButton(label: "Day-wise Sale", index: 1, icon: Icons.view_day),
                    _tabButton(label: "Month-wise Sale", index: 2, icon: Icons.calendar_view_month),
                    _tabButton(label: "All Bills", index: 0, icon: Icons.receipt_long),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              if (store.bills.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48.0),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.receipt_long_outlined, size: 56, color: Colors.grey),
                        SizedBox(height: 10),
                        Text(
                          'No sales recorded yet',
                          style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Generate bills at the Billing Counter to see real-time day and month sales.',
                          style: TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                )
              else if (viewMode == 1) ...[
                // DAY-WISE SALES BREAKDOWN
                for (final dayKey in sortedDays) ...[
                  _buildDayCard(context, dayKey, dayGroups[dayKey]!),
                  const SizedBox(height: 8),
                ],
              ] else if (viewMode == 2) ...[
                // MONTH-WISE SALES BREAKDOWN
                for (final monthKey in sortedMonths) ...[
                  _buildMonthCard(context, monthKey, monthGroups[monthKey]!),
                  const SizedBox(height: 8),
                ],
              ] else ...[
                // ALL INVOICES LIST
                for (final b in store.bills)
                  Card(
                    elevation: 0,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(color: Colors.grey.shade200),
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFF0D47A1).withValues(alpha: 0.1),
                        child: const Icon(Icons.receipt_long, color: Color(0xFF0D47A1)),
                      ),
                      title: Text(
                        'Inv #${b.no} • ${b.customer}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${b.lines.length} items • ${b.time.day}/${b.time.month}/${b.time.year}  ${b.time.hour.toString().padLeft(2, '0')}:${b.time.minute.toString().padLeft(2, '0')}',
                      ),
                      trailing: Text(
                        '₹${b.total.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          color: Color(0xFF006A6A),
                        ),
                      ),
                      onTap: () => showBillingStatementDialog(
                        context: context,
                        billNo: b.no,
                        customer: b.customer,
                        time: b.time,
                        total: b.total,
                        lines: b.lines,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _tabButton({required String label, required int index, required IconData icon}) {
    final isSelected = viewMode == index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => viewMode = index),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: isSelected ? const Color(0xFF0D47A1) : Colors.grey.shade700,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? const Color(0xFF0D47A1) : Colors.grey.shade700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statCard({
    required String title,
    required double amount,
    required String subtitle,
    required Color color,
    required IconData icon,
  }) {
    return Expanded(
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: color.withValues(alpha: 0.3)),
        ),
        color: color.withValues(alpha: 0.06),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(icon, size: 16, color: color),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '₹${amount.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(fontSize: 10.5, color: Colors.grey.shade700),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDayCard(BuildContext context, String dayKey, List<Bill> dayBills) {
    final dayTotal = dayBills.fold<double>(0, (s, b) => s + b.total);
    final parts = dayKey.split('-');
    final date = DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
    final dateDisplay = '${date.day} ${monthNames[date.month]} ${date.year}';

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: ExpansionTile(
        initiallyExpanded: true,
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF006A6A).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.calendar_today, color: Color(0xFF006A6A), size: 20),
        ),
        title: Text(
          dateDisplay,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        subtitle: Text(
          '${dayBills.length} transaction(s)',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Text(
              'DAY TOTAL',
              style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: Colors.grey),
            ),
            Text(
              '₹${dayTotal.toStringAsFixed(2)}',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 16,
                color: Color(0xFF006A6A),
              ),
            ),
          ],
        ),
        children: [
          const Divider(height: 1),
          for (final b in dayBills)
            ListTile(
              dense: true,
              title: Text(
                'Inv #${b.no} • ${b.customer}',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              subtitle: Text(
                '${b.lines.length} items • ${b.time.hour.toString().padLeft(2, '0')}:${b.time.minute.toString().padLeft(2, '0')}',
                style: const TextStyle(fontSize: 11),
              ),
              trailing: Text(
                '₹${b.total.toStringAsFixed(2)}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              onTap: () => showBillingStatementDialog(
                context: context,
                billNo: b.no,
                customer: b.customer,
                time: b.time,
                total: b.total,
                lines: b.lines,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMonthCard(BuildContext context, String monthKey, List<Bill> mBills) {
    final mTotal = mBills.fold<double>(0, (s, b) => s + b.total);
    final parts = monthKey.split('-');
    final year = parts[0];
    final mNum = int.parse(parts[1]);
    final monthDisplay = '${monthNames[mNum]} $year';

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.blue.shade200),
      ),
      child: ExpansionTile(
        initiallyExpanded: true,
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF0D47A1).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.assessment, color: Color(0xFF0D47A1), size: 20),
        ),
        title: Text(
          monthDisplay,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0D47A1)),
        ),
        subtitle: Text(
          'Total ${mBills.length} bills generated this month',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Text(
              'MONTH TOTAL',
              style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: Colors.grey),
            ),
            Text(
              '₹${mTotal.toStringAsFixed(2)}',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 18,
                color: Color(0xFF0D47A1),
              ),
            ),
          ],
        ),
        children: [
          const Divider(height: 1),
          for (final b in mBills)
            ListTile(
              dense: true,
              title: Text(
                'Inv #${b.no} • ${b.customer}',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              subtitle: Text(
                'Date: ${b.time.day}/${b.time.month}/${b.time.year}  ${b.time.hour.toString().padLeft(2, '0')}:${b.time.minute.toString().padLeft(2, '0')}',
                style: const TextStyle(fontSize: 11),
              ),
              trailing: Text(
                '₹${b.total.toStringAsFixed(2)}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              onTap: () => showBillingStatementDialog(
                context: context,
                billNo: b.no,
                customer: b.customer,
                time: b.time,
                total: b.total,
                lines: b.lines,
              ),
            ),
        ],
      ),
    );
  }
}
