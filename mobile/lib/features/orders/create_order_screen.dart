import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/ui.dart';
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
    if (!_form.currentState!.validate()) {
      HapticFeedback.heavyImpact();
      return;
    }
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
      HapticFeedback.mediumImpact();
      ref.invalidate(myOrdersProvider);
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
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            FadeSlideIn(child: _section(context, Icons.handyman_rounded, l10n.orderSectionWhat)),
            FadeSlideIn(
              index: 1,
              child: Wrap(spacing: 8, runSpacing: 8, children: [
                for (final c in categories)
                  ChoiceChip(
                    avatar: Icon(categoryIcon(c.slug), size: 18, color: _categoryId == c.id ? context.scheme.primary : context.palette.muted),
                    label: Text(c.name),
                    selected: _categoryId == c.id,
                    onSelected: (_) {
                      HapticFeedback.selectionClick();
                      setState(() => _categoryId = c.id);
                    },
                  ),
              ]),
            ),
            const SizedBox(height: 14),
            FadeSlideIn(
              index: 2,
              child: TextFormField(
                controller: _title,
                maxLength: 200,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: l10n.orderTitleLabel, counterText: ''),
                validator: _required,
              ),
            ),
            const SizedBox(height: 12),
            FadeSlideIn(
              index: 3,
              child: TextFormField(
                controller: _description,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: l10n.orderDescriptionLabel, alignLabelWithHint: true),
              ),
            ),
            const SizedBox(height: 28),
            FadeSlideIn(index: 4, child: _section(context, Icons.place_rounded, l10n.orderSectionWhere)),
            FadeSlideIn(
              index: 5,
              child: DropdownButtonFormField<int>(
                value: _cityId,
                decoration: InputDecoration(labelText: l10n.city),
                borderRadius: BorderRadius.circular(Radii.md),
                items: [for (final c in cities) DropdownMenuItem(value: c.id, child: Text(c.name))],
                onChanged: (v) => setState(() => _cityId = v),
                validator: (v) => v == null ? l10n.requiredField : null,
              ),
            ),
            const SizedBox(height: 12),
            FadeSlideIn(
              index: 6,
              child: TextFormField(
                controller: _street,
                decoration: InputDecoration(labelText: l10n.streetLabel),
                validator: _required,
              ),
            ),
            const SizedBox(height: 12),
            FadeSlideIn(
              index: 7,
              child: TextFormField(controller: _details, decoration: InputDecoration(labelText: l10n.addressDetailsLabel)),
            ),
            const SizedBox(height: 28),
            FadeSlideIn(index: 8, child: _section(context, Icons.payments_rounded, l10n.orderSectionBudget)),
            FadeSlideIn(
              index: 9,
              child: Row(children: [
                Expanded(
                  child: TextFormField(
                    controller: _from,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(labelText: l10n.budgetFromLabel),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _to,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(labelText: l10n.budgetToLabel),
                  ),
                ),
              ]),
            ),
            AnimatedSize(
              duration: Motion.normal,
              child: _error == null
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Text(_error!, style: TextStyle(color: context.palette.danger)),
                    ),
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: _busy || _categoryId == null ? null : _submit,
              icon: _busy
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.rocket_launch_rounded),
              label: Text(l10n.publish),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(BuildContext context, IconData icon, String title) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          Icon(icon, size: 20, color: context.scheme.primary),
          const SizedBox(width: 8),
          Text(title, style: context.text.titleLarge),
        ]),
      );
}
