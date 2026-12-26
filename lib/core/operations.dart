import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:uuid/uuid.dart';

import 'erp.dart';
import 'store.dart';

class OperationOutcome {
  const OperationOutcome(this.status, {this.result, this.canRetry = false});
  final String status;
  final Json? result;
  final bool canRetry;
}

class Operations {
  Operations(this.erp, this.store, this.currentOwner);

  final Erp erp;
  final ShopStore store;
  final String Function() currentOwner;
  final _busy = <String>{};

  String _fingerprint(String path, Json body) =>
      sha256.convert(utf8.encode(jsonEncode([path, body]))).toString();

  Future<OperationOutcome?> check(String scope) async {
    final owner = currentOwner();
    final row = await store.pending(owner, scope);
    if (row == null) return null;
    if (currentOwner() != owner) return const OperationOutcome('unknown');
    return _lookup(row);
  }

  Future<OperationOutcome> submit({
    required String scope,
    required String path,
    required Json body,
    Json recovery = const {},
  }) async {
    final owner = currentOwner();
    if (owner == ShopStore.guest || !_busy.add('$owner/$scope')) {
      throw const ShopError('Operasi sedang diproses atau sesi telah habis.');
    }
    try {
      final fingerprint = _fingerprint(path, body);
      final existing = await store.pending(owner, scope);
      if (existing != null) {
        final state = await _lookup(existing);
        if (state.status != 'not_found' ||
            !state.canRetry ||
            existing['fingerprint'] != fingerprint) {
          return state;
        }
      }
      final id = const Uuid().v4();
      final row =
          existing ??
          await store.begin(owner, scope, id, fingerprint, recovery);
      if (currentOwner() != owner ||
          (existing == null && row['operation_id'] != id)) {
        return const OperationOutcome('unknown');
      }
      try {
        final result = await erp.post(
          path,
          private: true,
          data: body,
          key: row['operation_id'] as String,
        );
        return await _finalize(row, result);
      } on ShopError {
        return await _lookup(row);
      }
    } finally {
      _busy.remove('$owner/$scope');
    }
  }

  Future<OperationOutcome> _lookup(Json row) async {
    final owner = row['owner'];
    if (currentOwner() != owner) return const OperationOutcome('unknown');
    try {
      final result = await erp.get(
        '/api/shop/operations/${segment(row['operation_id'] as String)}',
        private: true,
      );
      if (currentOwner() != owner) return const OperationOutcome('unknown');
      switch (result['status']) {
        case 'succeeded':
          return await _finalize(row, object(result['result']));
        case 'processing':
          return const OperationOutcome('processing');
        case 'failed':
          await store.resolve(row);
          return OperationOutcome('failed', result: result);
        case 'not_found':
          return OperationOutcome(
            'not_found',
            canRetry: result['retry_allowed'] == true,
          );
        default:
          return const OperationOutcome('unknown');
      }
    } on ShopError {
      return const OperationOutcome('unknown');
    }
  }

  Future<OperationOutcome> _finalize(Json row, Json result) async {
    if (currentOwner() != row['owner']) {
      return const OperationOutcome('unknown');
    }
    final scope = row['scope'] as String;
    final order = displayText(result['order_number']);
    final quotation = displayText(result['quotation_number']);
    if ((scope == 'checkout' && order == null) ||
        (scope == 'rfq' && quotation == null) ||
        (scope.startsWith('proof:') &&
            displayText(result['proof_id']) == null) ||
        (scope.startsWith('payment:') && result['accepted'] != true)) {
      return const OperationOutcome('unknown');
    }
    await store.resolve(
      row,
      ordered: scope == 'checkout',
      quotation: scope == 'rfq' ? quotation : null,
      proof: scope.startsWith('proof:')
          ? displayText(result['proof_id'])
          : null,
      payment: scope.startsWith('payment:')
          ? scope.substring('payment:'.length)
          : null,
    );
    return OperationOutcome('succeeded', result: result);
  }
}
