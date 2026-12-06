import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/gen/app_localizations.dart';
import '../catalog/catalog_data.dart';
import 'orders_data.dart';

class CreateOrderScreen extends ConsumerStatefulWidget {
  const CreateOrderScreen({super.key});

  @override
  ConsumerState<CreateOrderScreen> createState() => _CreateOrderScreenState();
}

class _CreateOrderScreenState extends ConsumerState<CreateOrderScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _street = TextEditingController();
  final _details = TextEditingController();
  final _from = TextEditingController();
  final _to = TextEditingController();
  int? _categoryId;
  int? _cityId;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_title, _description, _street, _details, _from, _to]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _required(String? v) => (v == null || v.trim().isEmpty) ? AppLocalizations.of(context).requiredField : null;

  int? _int(TextEditingController c) => int.tryParse(c.text.trim());

  String? _nullIfBlank(String s) => s.trim().isEmpty ? null : s.trim();

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(ordersRepositoryProvider).create(OrderInput(
            categoryId: _categoryId!,
            cityId: _cityId!,
            title: _title.text.trim(),
            street: _street.text.trim(),
            description: _nullIfBlank(_description.text),
            addressDetails: _nullIfBlank(_details.text),
            budgetFrom: _int(_from),
            budgetTo: _int(_to),
          ));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).orderCreated)));
      context.pop(true);
    } catch (e) {
      setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cities = ref.watch(citiesProvider).valueOrNull ?? const <Dict>[];
    final categories = ref.watch(categoriesProvider).valueOrNull ?? const <Dict>[];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.newOrder)),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            DropdownButtonFormField<int>(
              value: _categoryId,
              decoration: InputDecoration(labelText: l10n.categoryLabel),
              items: [for (final c in categories) DropdownMenuItem(value: c.id, child: Text(c.name))],
              onChanged: (v) => setState(() => _categoryId = v),
              validator: (v) => v == null ? l10n.requiredField : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _title,
              maxLength: 200,
              decoration: InputDecoration(labelText: l10n.orderTitleLabel),
              validator: _required,
            ),
            TextFormField(
              controller: _description,
              maxLines: 3,
              decoration: InputDecoration(labelText: l10n.orderDescriptionLabel),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              value: _cityId,
              decoration: InputDecoration(labelText: l10n.city),
              items: [for (final c in cities) DropdownMenuItem(value: c.id, child: Text(c.name))],
              onChanged: (v) => setState(() => _cityId = v),
              validator: (v) => v == null ? l10n.requiredField : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _street,
              decoration: InputDecoration(labelText: l10n.streetLabel),
              validator: _required,
            ),
            const SizedBox(height: 12),
            TextFormField(controller: _details, decoration: InputDecoration(labelText: l10n.addressDetailsLabel)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: TextFormField(
                  controller: _from,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: l10n.budgetFromLabel),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _to,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: l10n.budgetToLabel),
                ),
              ),
            ]),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: 24),
            FilledButton(onPressed: _busy ? null : _submit, child: Text(l10n.publish)),
          ],
        ),
      ),
    );
  }
}
