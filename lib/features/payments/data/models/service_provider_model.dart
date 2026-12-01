import '../../domain/entities/service_provider_entity.dart';

class ServiceProviderModel {
  const ServiceProviderModel({
    required this.id,
    required this.name,
    required this.category,
  });

  factory ServiceProviderModel.fromJson(Map<String, dynamic> json) {
    return ServiceProviderModel(
      id: json['id'] as String,
      name: json['name'] as String,
      category: json['category'] as String? ?? 'otros',
    );
  }

  final String id;
  final String name;
  final String category;

  ServiceProviderEntity toEntity() {
    return ServiceProviderEntity(id: id, name: name, category: category);
  }
}
