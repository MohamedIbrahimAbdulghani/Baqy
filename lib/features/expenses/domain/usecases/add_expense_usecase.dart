import '../../../gamaeya/domain/repositories/gamaeya_repository.dart';
import '../repositories/expense_repository.dart';

class AddExpenseUseCase {
  const AddExpenseUseCase(this._repository, [this._gamaeyaRepository]);

  final ExpenseRepository _repository;
  final GamaeyaRepository? _gamaeyaRepository;

  Future<int> call({
    required int amountInPiastres,
    required String description,
    required int categoryId,
    String source = 'text',
    DateTime? createdAt,
    String? note,
    double? foreignAmount,
    String? foreignCurrency,
    int? gamaeyaId,
  }) async {
    if (amountInPiastres <= 0) {
      throw ArgumentError('Amount must be positive.');
    }
    // 100,000,000 EGP = 10,000,000,000 piastres
    if (amountInPiastres > 100000000 * 100) {
      throw ArgumentError('Amount exceeds maximum limit of 100,000,000 EGP.');
    }

    // Strip control characters and cap at 60 chars
    final sanitizedDescription = description
        .replaceAll(RegExp(r'[\x00-\x1F\x7F-\x9F]'), '')
        .trim();

    if (sanitizedDescription.isEmpty) {
      throw ArgumentError('Description cannot be empty.');
    }

    final finalDescription = sanitizedDescription.length > 60
        ? sanitizedDescription.substring(0, 60)
        : sanitizedDescription;

    String? sanitizedNote;
    if (note != null) {
      final stripped = note
          .replaceAll(RegExp(r'[\x00-\x1F\x7F-\x9F]'), '')
          .trim();
      if (stripped.isNotEmpty) {
        sanitizedNote = stripped.length > 40 ? stripped.substring(0, 40) : stripped;
      }
    }

    if (_gamaeyaRepository != null) {
      final cat = await _repository.getCategoryById(categoryId);
      if (cat != null && cat.name.trim() == 'جمعيات') {
        final result = await _gamaeyaRepository.recordInstallmentExpense(
          gamaeyaId: gamaeyaId,
          amountInPiastres: amountInPiastres,
          paidAt: createdAt,
          source: source,
          note: sanitizedNote,
          foreignAmount: foreignAmount,
          foreignCurrency: foreignCurrency,
        );
        return result.transactionId;
      }
    }

    return _repository.addTransaction(
      amount: amountInPiastres,
      description: finalDescription,
      categoryId: categoryId,
      kind: 'expense',
      source: source,
      note: sanitizedNote,
      foreignAmount: foreignAmount,
      foreignCurrency: foreignCurrency,
      createdAt: createdAt ?? DateTime.now().toUtc(),
    );
  }
}

