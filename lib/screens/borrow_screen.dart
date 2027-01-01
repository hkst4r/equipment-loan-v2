import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:battery_plus/battery_plus.dart';

import '../model/borrower.dart';

class BorrowRequest {
  final String borrowerId;
  final XFile? photo;

  const BorrowRequest({required this.borrowerId, this.photo});
}

class BorrowScreen extends StatefulWidget {
  final String itemId;
  final String itemName;
  final List<Borrower> borrowers;
  final int Function(String) activeLoanCount;

  const BorrowScreen({
    super.key,
    required this.itemId,
    required this.itemName,
    required this.borrowers,
    required this.activeLoanCount,
  });

  @override
  State<BorrowScreen> createState() => _BorrowScreenState();
}

class _BorrowScreenState extends State<BorrowScreen> {
  final _picker = ImagePicker();
  final _battery = Battery();

  String? _borrowerId;
  XFile? _photo;

  bool _capturing = false;
  String? _cameraMessage;

  int get loanCount {
    final id = _borrowerId;

    return id == null ? 0 : widget.activeLoanCount(id);
  }

  Future<void> takePhoto() async {
    if (_capturing) return;

    setState(() {
      _capturing = true;
      _cameraMessage = null;
    });

    try {
      final level = await _battery.batteryLevel;

      if (!mounted) return;

      if (level < 15) {
        setState(() {
          _cameraMessage = 'Camera unavailable. Battery level: $level%.';
        });
        return;
      }

      final photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 1600,
        requestFullMetadata: false,
      );

      if (!mounted) return;

      if (photo != null) {
        setState(() => _photo = photo);
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _cameraMessage = 'Could not access the battery or camera.';
      });

      debugPrint(e.toString());
    } finally {
      if (mounted) {
        setState(() => _capturing = false);
      }
    }
  }

  void confirmLoan() {
    final id = _borrowerId;

    if (id == null || loanCount >= 2 || _capturing) {
      return;
    }

    Navigator.pop(context, BorrowRequest(borrowerId: id, photo: _photo));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final due = DateTime.now().add(const Duration(hours: 48));

    final formats = MaterialLocalizations.of(context);

    final dueText =
        '${formats.formatMediumDate(due)}, '
        '${formats.formatTimeOfDay(TimeOfDay.fromDateTime(due))}';

    return Scaffold(
      appBar: AppBar(title: const Text('New loan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(widget.itemName, style: theme.textTheme.headlineSmall),
          Text('${widget.itemId} | Available'),

          const SizedBox(height: 16),

          DropdownButtonFormField<String>(
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Borrower',
              border: OutlineInputBorder(),
            ),
            items: widget.borrowers.map((borrower) {
              return DropdownMenuItem(
                value: borrower.id,
                child: Text('${borrower.name} (${borrower.role.name})'),
              );
            }).toList(),
            onChanged: (value) {
              setState(() => _borrowerId = value);
            },
          ),

          const SizedBox(height: 12),

          if (_borrowerId != null) Text('Active loans: $loanCount of 2'),

          if (loanCount >= 2)
            Text(
              'Loan limit reached. Return an active loan first.',
              style: TextStyle(color: theme.colorScheme.error),
            ),

          const SizedBox(height: 16),

          InputDecorator(
            decoration: const InputDecoration(
              labelText: 'Due time',
              border: OutlineInputBorder(),
            ),
            child: Text(dueText),
          ),

          const SizedBox(height: 16),

          Text(
            'Condition photo (optional)',
            style: theme.textTheme.titleMedium,
          ),

          const SizedBox(height: 8),

          Card(
            child: SizedBox(
              height: 140,
              child: _photo == null
                  ? const Center(child: Text('No photo captured'))
                  : Image.file(File(_photo!.path), fit: BoxFit.contain),
            ),
          ),

          const SizedBox(height: 12),

          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              onPressed: _capturing ? null : takePhoto,
              child: Text(_photo == null ? 'Take photo' : 'Retake photo'),
            ),
          ),

          if (_photo != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: _capturing
                    ? null
                    : () => setState(() => _photo = null),
                child: const Text('Remove photo'),
              ),
            ),

          if (_cameraMessage != null)
            Text(
              _cameraMessage!,
              style: TextStyle(color: theme.colorScheme.error),
            ),

          const SizedBox(height: 16),

          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              onPressed: _borrowerId == null || loanCount >= 2 || _capturing
                  ? null
                  : confirmLoan,
              child: const Text('Confirm loan'),
            ),
          ),
        ],
      ),
    );
  }
}
