class LibraryBorrowRecord {
  final String id;
  final String bookTitle;
  final String? bookAuthor;
  final String borrowedDate;
  final String dueDate;
  final String? returnedDate;
  final double dailyFineRate;
  final double fineAmount;
  final String finePaymentStatus; // none | pending | approved | rejected

  const LibraryBorrowRecord({
    required this.id,
    required this.bookTitle,
    required this.bookAuthor,
    required this.borrowedDate,
    required this.dueDate,
    required this.returnedDate,
    required this.dailyFineRate,
    required this.fineAmount,
    required this.finePaymentStatus,
  });

  bool get isReturned => returnedDate != null;
  bool get hasFine => fineAmount > 0;
  bool get isPaid => finePaymentStatus == 'approved';
  bool get isPending => finePaymentStatus == 'pending';

  factory LibraryBorrowRecord.fromJson(Map<String, dynamic> json) {
    final book = json['book'] as Map<String, dynamic>?;
    return LibraryBorrowRecord(
      id: json['id'] as String,
      bookTitle: book?['title'] as String? ?? 'Unknown title',
      bookAuthor: book?['author'] as String?,
      borrowedDate: json['borrowedDate'] as String,
      dueDate: json['dueDate'] as String,
      returnedDate: json['returnedDate'] as String?,
      dailyFineRate: double.parse((json['dailyFineRate'] ?? 0).toString()),
      fineAmount: double.parse((json['fineAmount'] ?? 0).toString()),
      finePaymentStatus: json['finePaymentStatus'] as String? ?? 'none',
    );
  }
}

class LibraryFinesSummary {
  final List<LibraryBorrowRecord> records;
  final double totalOutstanding;

  const LibraryFinesSummary({
    required this.records,
    required this.totalOutstanding,
  });

  factory LibraryFinesSummary.fromJson(Map<String, dynamic> json) {
    return LibraryFinesSummary(
      records: (json['records'] as List<dynamic>)
          .map((e) => LibraryBorrowRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
      totalOutstanding: double.parse(
        (json['totalOutstanding'] ?? 0).toString(),
      ),
    );
  }
}
