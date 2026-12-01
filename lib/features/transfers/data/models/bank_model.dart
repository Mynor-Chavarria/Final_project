import '../../domain/entities/bank_entity.dart';

class BankModel {
  const BankModel({required this.id, required this.name, required this.code});

  factory BankModel.fromJson(Map<String, dynamic> json) {
    return BankModel(
      id: json['id'] as String,
      name: json['name'] as String,
      code: json['code'] as String? ?? '',
    );
  }

  final String id;
  final String name;
  final String code;

  BankEntity toEntity() => BankEntity(id: id, name: name, code: code);
}
