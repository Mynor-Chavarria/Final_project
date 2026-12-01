class ServiceProviderEntity {
  const ServiceProviderEntity({
    required this.id,
    required this.name,
    required this.category,
  });

  final String id;
  final String name;

  /// `energia`, `agua`, `telefonia`, `internet` u `otros`.
  final String category;
}
