enum IncidentStatus { resolved, cancelled, active }

class Incident {
  final int id;
  final String type;
  final IncidentStatus status;
  final String date;
  final String time;
  final String duration;
  final String location;
  final String? responder;

  Incident({
    required this.id,
    required this.type,
    required this.status,
    required this.date,
    required this.time,
    required this.duration,
    required this.location,
    this.responder,
  });

  factory Incident.fromJson(Map<String, dynamic> json) {
    return Incident(
      id: json['id'],
      type: json['type'],
      status: IncidentStatus.values.firstWhere(
        (e) => e.toString() == 'IncidentStatus.${json['status']}',
      ),
      date: json['date'],
      time: json['time'],
      duration: json['duration'],
      location: json['location'],
      responder: json['responder'],
    );
  }
}