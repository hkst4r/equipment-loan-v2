import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'dart:io';

import 'package:uuid/uuid.dart';

import 'screens/borrow_screen.dart';
import 'theme/app_theme.dart';

import 'model/borrower.dart';
import 'model/loan_v2.dart';
import 'services/database_service.dart';
import 'screens/borrower_form.dart';
import 'services/notification_service.dart';

const largeCatalogue = false;

final equipment = <String, String>{
  'ACM-01': 'Action Camera',
  'TRI-01': 'Travel tripod',
  'MIC-01': 'Shure microphone',
  'LPT-01': 'Dell Laptop',
  'AUD-01': 'Audio recorder',
  'GIM-01': 'Handheld gimbal',
  if (largeCatalogue)
    for (var i = 1; i <= 200; i++) 'KIT-$i': 'Media kit $i',
};

void main() {
  runApp(const MainApp());
}

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  ThemeMode themeMode = ThemeMode.light;

  void changeTheme(ThemeMode mode) {
    setState(() {
      themeMode = mode;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MCAST Equipment Loans',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      home: LoanDesk(themeMode: themeMode, onThemeChanged: changeTheme),
    );
  }
}

class LoanDesk extends StatefulWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;

  const LoanDesk({
    super.key,
    required this.themeMode,
    required this.onThemeChanged,
  });

  @override
  State<LoanDesk> createState() => _LoanDeskState();
}

class _LoanDeskState extends State<LoanDesk> {
  DatabaseService? database;

  List<Borrower> borrowers = [];
  List<LoanV2> loans = [];
  final notifications = NotificationService();
  bool demoReminder = false;

  int screen = 0;
  bool saving = false;
  String? loadError;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final opened = await DatabaseService.open(directory.path);

      if (!mounted) return;

      setState(() {
        database = opened;
        borrowers = opened.loadBorrowers();
        loans = opened.loadLoans();
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loadError = 'Could not load the database.';
      });
      debugPrint(e.toString());
    }
  }

  Future<void> showPhoto(LoanV2 loan) async {
    final path = loan.photoPath;

    if (path == null) return;

    final directory = await getApplicationDocumentsDirectory();

    final file = File('${directory.path}/$path');

    final exists = await file.exists();

    if (!mounted) return;

    if (!exists) {
      showMessage('Condition photo could not be found.');
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(equipment[loan.itemId] ?? loan.itemId),
        content: Image.file(
          file,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return const Text('Could not display photo.');
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> saveChange(
    Future<void> Function(DatabaseService) operation,
  ) async {
    final db = database;

    if (db == null || saving) return;

    setState(() => saving = true);

    try {
      await operation(db);

      if (!mounted) return;

      setState(() {
        borrowers = db.loadBorrowers();
        loans = db.loadLoans();
      });
    } catch (e) {
      if (!mounted) return;

      showMessage(
        e is StateError ? e.message.toString() : 'Could not save the change.',
      );
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  int activeLoanCount(String borrowerId) {
    return loans.where((loan) => loan.borrowerId == borrowerId).length;
  }

  String borrowerName(String id) {
    for (final borrower in borrowers) {
      if (borrower.id == id) return borrower.name;
    }
    return id;
  }

  bool isOnLoan(String itemId) {
    return loans.any((loan) => loan.itemId == itemId);
  }

  Future<void> editBorrower([Borrower? existing]) async {
    final borrower = await Navigator.push<Borrower>(
      context,
      MaterialPageRoute(
        builder: (context) => BorrowerForm(
          borrower: existing,
          existingIds: borrowers.map((b) => b.id).toSet(),
        ),
      ),
    );

    if (!mounted || borrower == null) return;

    await saveChange((db) => db.saveBorrower(borrower));
  }

  Future<void> borrow(String itemId) async {
    if (saving || isOnLoan(itemId)) return;

    if (borrowers.isEmpty) {
      showMessage('Add a borrower first.');
      return;
    }

    final request = await Navigator.push<BorrowRequest>(
      context,
      MaterialPageRoute(
        builder: (context) => BorrowScreen(
          itemId: itemId,
          itemName: equipment[itemId] ?? itemId,
          borrowers: borrowers,
          activeLoanCount: activeLoanCount,
        ),
      ),
    );

    if (!mounted || request == null) return;

    await saveChange((db) async {
      final loanId = const Uuid().v4();
      final now = DateTime.now();

      String? photoPath;
      File? storedPhoto;

      try {
        final photo = request.photo;

        if (photo != null) {
          final directory = await getApplicationDocumentsDirectory();

          photoPath = 'condition_photos/$loanId-${photo.name}';

          storedPhoto = File('${directory.path}/$photoPath');

          await storedPhoto.parent.create(recursive: true);

          await photo.saveTo(storedPhoto.path);
        }

        final loan = LoanV2(
          loanId: loanId,
          itemId: itemId,
          borrowerId: request.borrowerId,
          borrowedDateTime: now,
          dueDateTime: now.add(const Duration(hours: 48)),
          photoPath: photoPath,
        );

        await db.saveLoan(loan);

        try {
          await notifications.scheduleReminder(
            itemId: loan.itemId,
            itemName: equipment[loan.itemId] ?? loan.itemId,
            dueDateTime: loan.dueDateTime,
            demoMode: demoReminder,
          );
        } catch (e) {
          debugPrint('Reminder scheduling failed: $e');

          if (mounted) {
            showMessage('Loan saved, but reminder could not be scheduled.');
          }
        }
      } catch (_) {
        if (storedPhoto != null) {
          try {
            if (await storedPhoto.exists()) {
              await storedPhoto.delete();
            }
          } catch (e) {
            debugPrint(e.toString());
          }
        }

        rethrow;
      }
    });
  }

  Future<void> returnLoan(LoanV2 loan) async {
    await saveChange((db) async {
      await db.returnLoan(loan.loanId);
      try {
        await notifications.cancelReminder(loan.itemId);
      } catch (e) {
        debugPrint('Reminder cancellation failed: $e');

        if (mounted) {
          showMessage('Equipment returned, but reminder cancellation failed.');
        }
      }

      final path = loan.photoPath;

      if (path != null) {
        try {
          final directory = await getApplicationDocumentsDirectory();

          final file = File('${directory.path}/$path');

          if (await file.exists()) {
            await file.delete();
          }
        } catch (e) {
          debugPrint('Photo cleanup failed: $e');
        }
      }
    });
  }

  Widget buildCatalogue() {
    final entries = equipment.entries.toList();

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final item = entries[index];
        final onLoan = isOnLoan(item.key);

        return Card(
          child: ListTile(
            title: Text(item.value),
            subtitle: Text('${item.key} | ${onLoan ? 'On loan' : 'Available'}'),
            trailing: TextButton(
              onPressed: saving || onLoan ? null : () => borrow(item.key),
              child: Text(onLoan ? 'On loan' : 'Borrow'),
            ),
          ),
        );
      },
    );
  }

  Widget buildLoans() {
    if (loans.isEmpty) {
      return const Center(child: Text('No active loans'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: loans.length,
      itemBuilder: (context, index) {
        final loan = loans[index];

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  equipment[loan.itemId] ?? loan.itemId,
                  style: Theme.of(context).textTheme.titleMedium,
                ),

                Text(
                  '${borrowerName(loan.borrowerId)} | '
                  'Due ${formatDueTime(loan.dueDateTime)}',
                ),

                if (loan.dueDateTime.isBefore(DateTime.now()))
                  Text(
                    'Overdue',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),

                Wrap(
                  children: [
                    TextButton(
                      onPressed: saving ? null : () => returnLoan(loan),
                      child: const Text('Return'),
                    ),

                    if (loan.photoPath != null)
                      TextButton(
                        onPressed: () => showPhoto(loan),
                        child: const Text('Photo'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget buildUsers() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        FilledButton(
          onPressed: saving ? null : () => editBorrower(),
          child: const Text('Add user'),
        ),
        for (final borrower in borrowers)
          Card(
            child: ListTile(
              title: Text(borrower.name),
              subtitle: Text(
                '${borrower.role == BorrowerRole.student ? 'Student' : 'Lecturer'}'
                ' | ${activeLoanCount(borrower.id)} active loans',
              ),
              trailing: TextButton(
                onPressed: saving ? null : () => editBorrower(borrower),
                child: const Text('Edit'),
              ),
            ),
          ),
      ],
    );
  }

  Widget buildSettings() {
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Appearance', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        for (final mode in [ThemeMode.light, ThemeMode.dark])
          Card(
            color: widget.themeMode == mode
                ? scheme.secondaryContainer
                : scheme.surface,
            child: ListTile(
              title: Text(mode == ThemeMode.light ? 'Light' : 'Dark'),
              trailing: widget.themeMode == mode
                  ? const Icon(Icons.check)
                  : null,
              selected: widget.themeMode == mode,
              onTap: () => widget.onThemeChanged(mode),
            ),
          ),
        const SizedBox(height: 24),

        Text('Testing', style: Theme.of(context).textTheme.titleLarge),

        const SizedBox(height: 12),

        Card(
          child: SwitchListTile(
            title: const Text('Demo reminder'),
            subtitle: const Text('Schedule reminders after 30 seconds'),
            value: demoReminder,
            onChanged: (value) {
              setState(() {
                demoReminder = value;
              });
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    const titles = ['Catalogue', 'Loans', 'Users', 'Settings'];

    return Scaffold(
      appBar: AppBar(title: Text(titles[screen])),
      drawer: Drawer(
        child: ListView(
          children: [
            const DrawerHeader(child: Text('MCAST Equipment Loans')),
            for (var i = 0; i < titles.length; i++)
              ListTile(
                title: Text(titles[i]),
                selected: screen == i,
                onTap: () {
                  setState(() => screen = i);
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
      body: loadError != null
          ? Center(child: Text(loadError!))
          : database == null
          ? const Center(child: CircularProgressIndicator())
          : switch (screen) {
              0 => buildCatalogue(),
              1 => buildLoans(),
              2 => buildUsers(),
              _ => buildSettings(),
            },
    );
  }

  String formatDueTime(DateTime dt) {
    final formats = MaterialLocalizations.of(context);
    final date = formats.formatMediumDate(dt);
    final time = formats.formatTimeOfDay(TimeOfDay.fromDateTime(dt));

    return '$date at $time';
  }
}
