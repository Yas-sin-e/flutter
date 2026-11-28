import 'classe.dart';

class Etudiant {
  int? id;
  String nom;
  String prenom;
  String? dateNais; // yyyy-MM-dd
  Classe? classe;

  Etudiant({
    this.id,
    required this.nom,
    required this.prenom,
    this.dateNais,
    this.classe,
  });

  factory Etudiant.fromMap(Map<String, dynamic> map) {
    String? rawDate = map["dateNais"];
    if (rawDate != null && rawDate.length > 10) {
      rawDate = rawDate.substring(0, 10);
    }
    return Etudiant(
      id: map["id"],
      nom: map["nom"] ?? "",
      prenom: map["prenom"] ?? "",
      dateNais: rawDate,
      classe: map["classe"] == null ? null : Classe.fromMap(map["classe"]),
    );
  }

  Map<String, dynamic> toMap() => {
        "id": id,
        "nom": nom,
        "prenom": prenom,
        "dateNais": dateNais,
        "classe": classe?.toMap(),
      };

  // Needed so DropdownButton can compare two Etudiant objects by value.
  @override
  bool operator ==(Object other) => other is Etudiant && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
