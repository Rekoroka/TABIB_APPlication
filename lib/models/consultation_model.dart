class Consultation {
  final String id;
  final String patientName;
  final String aiDiagnosis;
  final double confidence;
  final String status;
  final DateTime? createdAt;
  final String? doctorName;

  Consultation({
    required this.id,
    required this.patientName,
    required this.aiDiagnosis,
    required this.confidence,
    required this.status,
    this.createdAt,
    this.doctorName,
  });

  // Factory constructor optimized for REST API JSON
  factory Consultation.fromJson(Map<String, dynamic> json) {
    return Consultation(
      id: json['id']?.toString() ?? '',
      patientName: json['patient_name'] ?? 'Patient',
      aiDiagnosis: json['ai_diagnosis'] ?? 'N/A',
      confidence: (json['confidence'] ?? 0.0).toDouble(),
      status: json['status'] ?? 'pending',
      doctorName: json['doctor_name'],
      // Standard ISO 8601 string parsing (replaces Firebase Timestamp)
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'])
          : null,
    );
  }

  // Method to convert the object back to JSON (useful for POST/PUT requests)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'patient_name': patientName,
      'ai_diagnosis': aiDiagnosis,
      'confidence': confidence,
      'status': status,
      'created_at': createdAt?.toIso8601String(),
    };
  }
}
