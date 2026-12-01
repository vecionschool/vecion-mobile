import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/sessions/sessions_repository.dart';
import '../../../../shared/widgets/app_header_bar.dart';
import '../../home/data/parent_home_repository.dart';
import '../data/parent_fees_models.dart';
import '../data/parent_fees_repository.dart';

class PayInvoiceScreen extends ConsumerStatefulWidget {
  final ChildInvoice invoice;
  final String studentId;
  const PayInvoiceScreen({
    super.key,
    required this.invoice,
    required this.studentId,
  });

  @override
  ConsumerState<PayInvoiceScreen> createState() => _PayInvoiceScreenState();
}

class _PayInvoiceScreenState extends ConsumerState<PayInvoiceScreen> {
  final _amountController = TextEditingController();
  final _referenceController = TextEditingController();
  String _method = 'bank_transfer';
  PlatformFile? _file;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _amountController.text = widget.invoice.outstanding.toStringAsFixed(0);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _referenceController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.pickFiles(withReadStream: false);
    if (result == null || result.files.isEmpty) return;
    setState(() => _file = result.files.first);
  }

  Future<void> _submit() async {
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Enter a valid amount.');
      return;
    }
    if (_file?.path == null) {
      setState(() => _error = 'Attach proof of payment (receipt/screenshot).');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref
          .read(parentFeesRepositoryProvider)
          .submitProofOfPayment(
            invoiceId: widget.invoice.id,
            amount: amount,
            method: _method,
            reference: _referenceController.text.trim().isEmpty
                ? null
                : _referenceController.text.trim(),
            filePath: _file!.path!,
          );
      ref.invalidate(childFeesProvider(widget.studentId));
      ref.invalidate(childPaymentsProvider(widget.studentId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Proof of payment submitted. Awaiting school approval.',
            ),
          ),
        );
        context.pop();
      }
    } catch (_) {
      setState(() {
        _submitting = false;
        _error = 'Could not submit proof of payment. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bank = ref.watch(bankSettingsProvider);
    final child = ref.watch(selectedChildProvider);
    final term = ref.watch(currentTermProvider);
    final invoice = widget.invoice;
    final subtotal = (invoice.amount - invoice.amountPaid).clamp(0, invoice.amount);

    return Scaffold(
      appBar: AppHeaderBar(
        title: 'Pay ${widget.invoice.feeStructure?.name ?? 'Fee'}',
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (invoice.isOverdue) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFCA5A5)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.warning_amber_rounded, color: kErrorColor),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'This invoice is overdue.',
                              style: TextStyle(color: kErrorColor, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: kErrorColor,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                'Overdue',
                                style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                        if (invoice.lateFeeAmount > 0) ...[
                          const SizedBox(height: 4),
                          Text(
                            'A late fee of ₦${invoice.lateFeeAmount.toStringAsFixed(0)} has been applied to this invoice.',
                            style: const TextStyle(color: kErrorColor, fontSize: 12),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (child != null) _DetailRow(label: 'Student', value: child.fullName),
                if (child?.className != null) _DetailRow(label: 'Class', value: child!.className!),
                term.maybeWhen(
                  data: (t) => (t.termName != null && t.sessionLabel != null)
                      ? _DetailRow(label: 'Term', value: '${t.termName} ${t.sessionLabel}')
                      : const SizedBox.shrink(),
                  orElse: () => const SizedBox.shrink(),
                ),
                _DetailRow(label: 'Due Date', value: invoice.dueDate),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(height: 1),
                ),
                _DetailRow(label: 'Subtotal', value: '₦${subtotal.toStringAsFixed(0)}'),
                if (invoice.lateFeeAmount > 0)
                  _DetailRow(
                    label: 'Late Fee',
                    value: '₦${invoice.lateFeeAmount.toStringAsFixed(0)}',
                    valueColor: kErrorColor,
                  ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Divider(height: 1),
                ),
                _DetailRow(
                  label: 'Total to Pay',
                  value: '₦${invoice.outstanding.toStringAsFixed(0)}',
                  bold: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          bank.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (b) {
              if (b.bankName == null && b.accountNumber == null) {
                return const SizedBox.shrink();
              }
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF2FB),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pay into the school account, then upload proof below',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (b.bankName != null)
                      Text(
                        'Bank: ${b.bankName}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    if (b.accountNumber != null)
                      Text(
                        'Account No: ${b.accountNumber}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    if (b.accountName != null)
                      Text(
                        'Account Name: ${b.accountName}',
                        style: const TextStyle(fontSize: 13),
                      ),
                  ],
                ),
              );
            },
          ),
          const Text(
            'Amount Paid',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              prefixText: '₦ ',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Select Payment Method',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              children: [
                RadioGroup<String>(
                  groupValue: _method,
                  onChanged: (v) => setState(() => _method = v ?? _method),
                  child: const RadioListTile<String>(
                    value: 'bank_transfer',
                    title: Text('Bank Transfer'),
                    subtitle: Text('Pay into the school account, then upload proof'),
                  ),
                ),
                const Divider(height: 1),
                const Opacity(
                  opacity: 0.5,
                  child: IgnorePointer(
                    child: ListTile(
                      leading: Icon(Icons.radio_button_unchecked, color: kGreyColor),
                      title: Text('Pay with Card'),
                      subtitle: Text('Coming soon'),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Reference (optional)',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _referenceController,
            decoration: const InputDecoration(
              hintText: 'e.g. GTB-TRF-20260623-001',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Proof of Payment',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          if (_file != null)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.insert_drive_file_outlined,
                    size: 18,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(_file!.name, overflow: TextOverflow.ellipsis),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => setState(() => _file = null),
                  ),
                ],
              ),
            ),
          OutlinedButton.icon(
            onPressed: _pickFile,
            icon: const Icon(Icons.attach_file),
            label: const Text('Attach Receipt/Screenshot'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text('Submit Payment Proof'),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;
  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: kGreyColor, fontSize: 13)),
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontWeight: bold ? FontWeight.bold : FontWeight.w600,
              fontSize: bold ? 16 : 13,
            ),
          ),
        ],
      ),
    );
  }
}
