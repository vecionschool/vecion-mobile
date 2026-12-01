import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_header_bar.dart';
import '../data/parent_school_life_models.dart';
import '../data/parent_school_life_repository.dart';

const _kPaymentMethods = [
  ('bank_transfer', 'Bank Transfer'),
  ('card', 'Card'),
  ('cash', 'Cash'),
  ('wallet', 'Wallet'),
];

/// Submits proof of payment for one or more unpaid fines. The backend takes
/// one payment proof per borrow record, so "Pay All" submits the same
/// receipt against every record in [records] — mirroring how a parent would
/// actually pay: one bank transfer covering the whole outstanding balance.
class PayFineScreen extends ConsumerStatefulWidget {
  final String studentId;
  final List<LibraryBorrowRecord> records;
  final double total;
  const PayFineScreen({
    super.key,
    required this.studentId,
    required this.records,
    required this.total,
  });

  @override
  ConsumerState<PayFineScreen> createState() => _PayFineScreenState();
}

class _PayFineScreenState extends ConsumerState<PayFineScreen> {
  final _referenceController = TextEditingController();
  String _method = 'bank_transfer';
  PlatformFile? _file;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _referenceController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.pickFiles(withReadStream: false);
    if (result == null || result.files.isEmpty) return;
    setState(() => _file = result.files.first);
  }

  Future<void> _submit() async {
    if (_file?.path == null) {
      setState(() => _error = 'Attach proof of payment (receipt/screenshot).');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final repo = ref.read(parentSchoolLifeRepositoryProvider);
      for (final record in widget.records) {
        await repo.submitFinePaymentProof(
          borrowId: record.id,
          amount: record.fineAmount,
          method: _method,
          reference: _referenceController.text.trim().isEmpty
              ? null
              : _referenceController.text.trim(),
          filePath: _file!.path!,
        );
      }
      ref.invalidate(childLibraryFinesProvider(widget.studentId));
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
    return Scaffold(
      appBar: const AppHeaderBar(title: 'Confirm Payment'),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Paying ${widget.records.length} outstanding fine${widget.records.length == 1 ? '' : 's'}',
            style: const TextStyle(color: kGreyColor),
          ),
          const SizedBox(height: 12),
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
                Text(
                  'Fine Breakdown',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                ...widget.records.map(
                  (r) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            r.bookTitle,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        Text('₦${r.fineAmount.toStringAsFixed(0)}'),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '₦${widget.total.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: kErrorColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Payment Method',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: _kPaymentMethods.map((m) {
              final (value, label) = m;
              return ChoiceChip(
                label: Text(label),
                selected: _method == value,
                onSelected: (_) => setState(() => _method = value),
              );
            }).toList(),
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
              hintText: 'e.g. GTB-TRF-20260623-002',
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
                  : Text('Pay ₦${widget.total.toStringAsFixed(0)} Now'),
            ),
          ),
        ],
      ),
    );
  }
}
