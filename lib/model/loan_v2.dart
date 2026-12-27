import 'package:uuid/uuid.dart';

class LoanV2 {
  final String loanId;
  final String itemId;
  final String borrowerId;
  final DateTime borrowedDateTime;
  final DateTime dueDateTime;
  final String? photoPath;

  LoanV2({
    String? loanId,
    required this.itemId,
    required this.borrowerId,
    required this.borrowedDateTime,
    required this.dueDateTime,
    this.photoPath,
  }) : loanId = loanId ?? const Uuid().v4();

  factory LoanV2.fromMap(Map<String, dynamic> map) {
    return LoanV2(
      loanId: map['loanId'] as String,
      itemId: map['itemId'] as String,
      borrowerId: map['borrowerId'] as String,
      borrowedDateTime: DateTime.parse(map['borrowedDateTime'] as String)
          .toLocal(),
      dueDateTime: DateTime.parse(map['dueDateTime'] as String).toLocal(),
      photoPath: map['photoPath'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'loanId': loanId,
      'itemId': itemId,
      'borrowerId': borrowerId,
      'borrowedDateTime': borrowedDateTime.toUtc().toIso8601String(),
      'dueDateTime': dueDateTime.toUtc().toIso8601String(),
      'photoPath': photoPath,
    };
  }
}
