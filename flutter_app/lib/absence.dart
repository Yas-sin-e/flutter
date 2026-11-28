import 'etudiant.dart';
import 'matiere.dart';

class Absence {
  int? id;
  String? dateA; // yyyy-MM-dd
  double nha;
  Etudiant? etudiant;
  Matiere? matiere;

  Absence({
    this.id,
    this.dateA,
    required this.nha,
    this.etudiant,
    this.matiere,
  });

  factory Absence.fromMap(Map<String, dynamic> map) {
    String? rawDate = map["dateA"];
    if (rawDate != null && rawDate.length > 10) {
      rawDate = rawDate.substring(0, 10);
    }
    return Absence(
      id: map["id"],
      dateA: rawDate,
      nha: (map["nha"] ?? 0.0).toDouble(),
      etudiant:
          map["etudiant"] == null ? null : Etudiant.fromMap(map["etudiant"]),
      matiere: map["matiere"] == null ? null : Matiere.fromMap(map["matiere"]),
    );
  }

  Map<String, dynamic> toMap() => {
        "id": id,
        "dateA": dateA,
        "nha": nha,
        "etudiant": etudiant?.toMap(),
        "matiere": matiere?.toMap(),
      };
}
