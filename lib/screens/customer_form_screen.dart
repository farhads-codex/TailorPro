import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/widgets.dart';
import '../data/demo_store.dart';
import '../state/app_state.dart';

class CustomerFormScreen extends StatefulWidget {
  const CustomerFormScreen({super.key});

  @override
  State<CustomerFormScreen> createState() => _CustomerFormScreenState();
}

class _CustomerFormScreenState extends State<CustomerFormScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _notes = TextEditingController();
  String? nameError;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => nameError = context.trNow('required'));
      return;
    }
    final store = context.read<DemoStore>();
    final c = store.addCustomer(
      name: name,
      phone: _phone.text.trim(),
      address: _address.text.trim(),
      notes: _notes.text.trim(),
    );
    snack(context, '${context.trNow('saved')}: ${c.code}');
    Navigator.pop(context, c);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('add_customer'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: dec(context.tr('name')).copyWith(errorText: nameError),
            onChanged: (_) {
              if (nameError != null) setState(() => nameError = null);
            },
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: dec(context.tr('phone'), hint: '03XX XXXXXXX'),
          ),
          const SizedBox(height: 14),
          TextField(controller: _address, decoration: dec(context.tr('address'))),
          const SizedBox(height: 14),
          TextField(controller: _notes, maxLines: 3, decoration: dec(context.tr('notes'))),
          const SizedBox(height: 8),
          Text(context.tr('id_auto_note'), style: const TextStyle(color: kGrey, fontSize: 12)),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save),
            label: Text(context.tr('save')),
          ),
        ],
      ),
    );
  }
}
