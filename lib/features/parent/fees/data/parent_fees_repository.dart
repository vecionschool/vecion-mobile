import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import 'parent_fees_models.dart';

class ParentFeesRepository {
  final ApiClient _client;
  ParentFeesRepository(this._client);

  Future<List<ChildInvoice>> getChildFees(String studentId) async {
    final json = await _client.get<List<dynamic>>(
      '/parents/me/children/$studentId/fees',
    );
    return json
        .map((e) => ChildInvoice.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<ChildPayment>> getChildPayments(String studentId) async {
    final json = await _client.get<List<dynamic>>(
      '/parents/me/children/$studentId/payments',
    );
    return json
        .map((e) => ChildPayment.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> submitProofOfPayment({
    required String invoiceId,
    required double amount,
    required String method,
    String? reference,
    required String filePath,
  }) async {
    final form = FormData.fromMap({
      'amount': amount,
      'method': method,
      if (reference != null && reference.isNotEmpty) 'reference': reference,
      'file': await MultipartFile.fromFile(
        filePath,
        filename: filePath.split('/').last,
      ),
    });
    await _client.post(
      '/finance/invoices/$invoiceId/proof-of-payment',
      body: form,
    );
  }

  Future<List<int>> downloadReceiptPdf(String paymentId) {
    return _client.getBytes('/finance/payments/$paymentId/receipt/pdf');
  }

  Future<SchoolBankSettings> getBankSettings() async {
    final json = await _client.get<Map<String, dynamic>>('/finance/settings');
    return SchoolBankSettings.fromJson(json);
  }
}

final parentFeesRepositoryProvider = Provider<ParentFeesRepository>((ref) {
  return ParentFeesRepository(ref.watch(apiClientProvider));
});

final childFeesProvider = FutureProvider.autoDispose
    .family<List<ChildInvoice>, String>((ref, studentId) {
      return ref.watch(parentFeesRepositoryProvider).getChildFees(studentId);
    });

final childPaymentsProvider = FutureProvider.autoDispose
    .family<List<ChildPayment>, String>((ref, studentId) {
      return ref
          .watch(parentFeesRepositoryProvider)
          .getChildPayments(studentId);
    });

final bankSettingsProvider = FutureProvider.autoDispose<SchoolBankSettings>((
  ref,
) {
  return ref.watch(parentFeesRepositoryProvider).getBankSettings();
});
