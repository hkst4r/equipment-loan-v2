import 'package:material_ui/material_ui.dart';

import '../model/borrower.dart';

class BorrowerForm extends StatefulWidget {
  final Borrower? borrower;
  final Set<String> existingIds;

  const BorrowerForm({super.key, this.borrower, required this.existingIds});

  @override
  State<BorrowerForm> createState() => _BorrowerFormState();
}

class _BorrowerFormState extends State<BorrowerForm> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _idController;
  late BorrowerRole _role;

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(text: widget.borrower?.name ?? '');

    _idController = TextEditingController(text: widget.borrower?.id ?? '');

    _role = widget.borrower?.role ?? BorrowerRole.student;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _idController.dispose();
    super.dispose();
  }

  void save() {
    if (!_formKey.currentState!.validate()) return;

    final borrower = Borrower(
      id: _idController.text.trim(),
      name: _nameController.text.trim(),
      role: _role,
    );

    Navigator.pop(context, borrower);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.borrower == null ? 'Add user' : 'Edit user'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Full name',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Enter a name';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _idController,
              readOnly: widget.borrower != null,
              decoration: const InputDecoration(
                labelText: 'Student or staff ID',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final id = value?.trim() ?? '';

                if (id.isEmpty) {
                  return 'Enter an ID';
                }

                if (widget.borrower == null &&
                    widget.existingIds.contains(id)) {
                  return 'This ID already exists';
                }

                return null;
              },
            ),
            const SizedBox(height: 16),
            const Text('Role'),
            DropdownButton<BorrowerRole>(
              value: _role,
              isExpanded: true,
              items: const [
                DropdownMenuItem(
                  value: BorrowerRole.student,
                  child: Text('Student'),
                ),
                DropdownMenuItem(
                  value: BorrowerRole.lecturer,
                  child: Text('Lecturer'),
                ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _role = value);
                }
              },
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: save, child: const Text('Save user')),
          ],
        ),
      ),
    );
  }
}
