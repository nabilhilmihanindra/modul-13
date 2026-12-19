class Loan {
  final int id;
  final int bookId;
  final int userId;
  final String tanggalPinjam;
  final String tanggalKembali;
  final String status;

  Loan({
    required this.id,
    required this.bookId,
    required this.userId,
    required this.tanggalPinjam,
    required this.tanggalKembali,
    required this.status,
  });

  factory Loan.fromJson(Map<String, dynamic> json) {
    return Loan(
      id: int.parse(json['id'].toString()),
      bookId: int.parse(json['book_id'].toString()),
      userId: int.parse(json['user_id'].toString()),
      tanggalPinjam: json['tanggal_pinjam'] ?? '',
      tanggalKembali: json['tanggal_kembali'] ?? '',
      status: json['status'] ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'book_id': bookId,
    'user_id': userId,
    'tanggal_pinjam': tanggalPinjam,
    'tanggal_kembali': tanggalKembali,
    'status': status,
  };

  factory Loan.fromMap(Map<String, dynamic> map) => Loan.fromJson(map);
}
