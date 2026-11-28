import 'etudiant.dart';
import 'matiere.dart';

class Note {
  int? id;
  double tp1;
  double tp2;
  double ds;
  double examen; // Replaced dc with examen
  double moyenne;
  Etudiant? etudiant;
  Matiere? matiere;

  Note({
    this.id,
    required this.tp1,
    required this.tp2,
    required this.ds,
    required this.examen,
    required this.moyenne,
    this.etudiant,
    this.matiere,
  });

  /// Which grades count for a subject type ("-" on the report otherwise).
  static bool usesTp(Matiere? m) => m?.type == "ATELIER" || m?.type == "MIXTE";
  static bool usesExam(Matiere? m) => m?.type != "ATELIER";

  /// Same formula as Note.updateMoyenne() in the backend.
  double get computedMoyenne {
    final tp = (tp1 + tp2) / 2;
    final cours = ds * 0.4 + examen * 0.6;
    final double m;
    switch (matiere?.type) {
      case "ATELIER":
        m = tp;
        break;
      case "MIXTE":
        m = tp * 0.4 + cours * 0.6;
        break;
      default:
        m = cours;
    }
    return (m * 100).round() / 100;
  }

  factory Note.fromMap(Map<String, dynamic> map) {
    final note = Note(
      id: map["id"],
      tp1: (map["tp1"] ?? 0.0).toDouble(),
      tp2: (map["tp2"] ?? 0.0).toDouble(),
      ds: (map["ds"] ?? 0.0).toDouble(),
      examen: (map["examen"] ?? map["dc"] ?? 0.0).toDouble(),
      moyenne: (map["moyenne"] ?? map["valeurTotal"] ?? 0.0).toDouble(),
      etudiant:
          map["etudiant"] == null ? null : Etudiant.fromMap(map["etudiant"]),
      matiere: map["matiere"] == null ? null : Matiere.fromMap(map["matiere"]),
    );
    note.moyenne = note.computedMoyenne;
    return note;
  }

  Map<String, dynamic> toMap() => {
        "id": id,
        "tp1": tp1,
        "tp2": tp2,
        "ds": ds,
        "examen": examen,
        "moyenne": computedMoyenne,
        "etudiant": etudiant?.toMap(),
        "matiere": matiere?.toMap(),
      };
}
