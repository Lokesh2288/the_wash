class SupportAgentModel {
  final String id;
  final String employeeId;
  final String name;
  final String designation;
  final String? photoUrl;
  final bool isOnline;
  final DateTime assignedAt;
  final double? rating;

  const SupportAgentModel({
    required this.id,
    required this.employeeId,
    required this.name,
    required this.designation,
    this.photoUrl,
    required this.isOnline,
    required this.assignedAt,
    this.rating,
  });
}