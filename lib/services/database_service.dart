import 'package:hive_ce/hive.dart';

import '../model/borrower.dart';
import '../model/loan_v2.dart';

class DatabaseService {
  final Box<Map> _borrowersBox;
  final Box<Map> _loansBox;

  DatabaseService._(this._borrowersBox, this._loansBox);

  static Future<DatabaseService> open(String path) async {
    Hive.init(path);

    final borrowersBox = await Hive.openBox<Map>('borrowers');
    final loansBox = await Hive.openBox<Map>('loans');

    return DatabaseService._(borrowersBox, loansBox);
  }

  // Borrower operations

  Future<void> saveBorrower(Borrower borrower) async {
    await _borrowersBox.put(borrower.id, borrower.toMap());
  }

  List<Borrower> loadBorrowers() {
    return _borrowersBox.values
        .map((data) => Borrower.fromMap(Map<String, dynamic>.from(data)))
        .toList();
  }

  // Loan operations

  Future<void> saveLoan(LoanV2 loan) async {
    if (!_borrowersBox.containsKey(loan.borrowerId)) {
      throw StateError('Borrower does not exist.');
    }

    await _loansBox.put(loan.loanId, loan.toMap());
  }

  List<LoanV2> loadLoans() {
    return _loansBox.values
        .map((data) => LoanV2.fromMap(Map<String, dynamic>.from(data)))
        .toList();
  }

  Future<void> returnLoan(String loanId) async {
    await _loansBox.delete(loanId);
  }
}
