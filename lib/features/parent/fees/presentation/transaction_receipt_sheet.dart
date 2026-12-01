import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../app/theme.dart';
import '../data/parent_fees_models.dart';
import '../data/parent_fees_repository.dart';

void showTransactionReceiptSheet(BuildContext context, ChildPayment payment) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _TransactionReceiptSheet(payment: payment),
  );
}

class _TransactionReceiptSheet extends ConsumerStatefulWidget {
  final ChildPayment payment;
  const _TransactionReceiptSheet({required this.payment});

  @override
  ConsumerState<_TransactionReceiptSheet> createState() =>
      _TransactionReceiptSheetState();
}

class _TransactionReceiptSheetState
    extends ConsumerState<_TransactionReceiptSheet> {
  bool _working = false;

  Future<File> _fetchPdf() async {
    final bytes = await ref
        .read(parentFeesRepositoryProvider)
        .downloadReceiptPdf(widget.payment.id);
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/receipt-${widget.payment.id}.pdf');
    await file.writeAsBytes(bytes);
    return file;
  }

  Future<void> _download() async {
    setState(() => _working = true);
    try {
      final file = await _fetchPdf();
      await OpenFilex.open(file.path);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not download the receipt.')),
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _share() async {
    setState(() => _working = true);
    try {
      final file = await _fetchPdf();
      await SharePlus.instance.share(ShareParams(files: [XFile(file.path)]));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not share the receipt.')),
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.payment;
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Transaction Receipt',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Successful',
                  style: TextStyle(
                    color: kSuccessColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.feeStructureName ?? 'Payment',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Divider(height: 24),
                _ReceiptRow(
                  label: 'Payment Date',
                  value: DateFormat('d MMM yyyy').format(p.createdAt),
                ),
                _ReceiptRow(label: 'Method', value: p.method),
                if (p.reference != null)
                  _ReceiptRow(label: 'Reference', value: p.reference!),
                const Divider(height: 24),
                _ReceiptRow(
                  label: 'Total Paid',
                  value: '₦${p.amount.toStringAsFixed(0)}',
                  bold: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _working ? null : _download,
                  child: const Text('Download Receipt'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _working ? null : _share,
                  child: _working
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Share Receipt'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  const _ReceiptRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: kGreyColor)),
          Text(
            value,
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.w600,
              color: bold ? kSuccessColor : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}
