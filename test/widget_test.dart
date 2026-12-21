import 'dart:convert';

import 'package:equipment_loan_v1_starter_app/model/loan.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('The bundled starter loans can be loaded', () async {
    final source = await rootBundle.loadString(
      'assets/legacy_loans.json',
    );

    final data = jsonDecode(source) as Map<String, dynamic>;

    expect(data['version'], 1);
    expect(data['activeLoans'], isA<List<dynamic>>());
  });

  test('A loan retains its ID, equipment and dates after JSON storage', () {
    final start = DateTime.utc(2026, 12, 21);

    final loan = Loan(
      itemId: 'ACM-01',
      borrowedDateTime: start,
      dueDateTime: start.add(const Duration(hours: 48)),
    );

    final stored =
        jsonDecode(jsonEncode(loan)) as Map<String, dynamic>;

    expect(
      Loan.fromJson(stored).toJson(),
      equals(loan.toJson()),
    );
  });
}