import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:equipment_loan_v1_starter_app/model/borrower.dart';
import 'package:equipment_loan_v1_starter_app/model/loan_v2.dart';
import 'package:equipment_loan_v1_starter_app/services/database_service.dart';

void main() {
  test('Store, reload and return a loan', () async {
    final directory = await Directory.systemTemp.createTemp();

    addTearDown(() async {
      await Hive.close();
      await directory.delete(recursive: true);
    });

    var database = await DatabaseService.open(directory.path);

    const borrower = Borrower(
      id: 'ST001',
      name: 'Alex Example',
      role: BorrowerRole.student,
    );

    await database.saveBorrower(borrower);

    final now = DateTime.now();

    final loan = LoanV2(
      itemId: 'ACM-01',
      borrowerId: borrower.id,
      borrowedDateTime: now,
      dueDateTime: now.add(const Duration(hours: 48)),
    );

    await database.saveLoan(loan);

    // Close and reopen the database.
    await Hive.close();

    database = await DatabaseService.open(directory.path);

    expect(database.loadBorrowers().single.name, borrower.name);
    expect(database.loadLoans().length, 1);

    final loadedLoan = database.loadLoans().single;

    expect(loadedLoan.loanId, loan.loanId);
    expect(loadedLoan.itemId, loan.itemId);
    expect(loadedLoan.borrowerId, borrower.id);
    expect(loadedLoan.dueDateTime, loan.dueDateTime);
    expect(loadedLoan.photoPath, isNull);

    await database.returnLoan(loan.loanId);

    await Hive.close();
    database = await DatabaseService.open(directory.path);

    expect(database.loadLoans(), isEmpty);
  });
  //qed naqlu d database u nifhuha, data persistence when closed, not in memory, ma jintiflx meta jintefa
}
