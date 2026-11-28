import 'departement.dart';

class Classe {
  int? codClass;
  String nomClass;
  int nbreEtud;
  Departement? departement;

  Classe(
      {this.codClass,
      required this.nomClass,
      this.nbreEtud = 0,
      this.departement});

  factory Classe.fromMap(Map<String, dynamic> map) => Classe(
        codClass: map["codClass"],
        nomClass: map["nomClass"] ?? "",
        nbreEtud: map["nbreEtud"] ?? 0,
        departement: map["departement"] == null
            ? null
            : Departement.fromMap(map["departement"]),
      );

  Map<String, dynamic> toMap() => {
        "codClass": codClass,
        "nomClass": nomClass,
        "nbreEtud": nbreEtud,
        "departement": departement?.toMap(),
      };

  // Needed so DropdownButton can compare two Classe objects by value.
  @override
  bool operator ==(Object other) =>
      other is Classe && other.codClass == codClass;

  @override
  int get hashCode => codClass.hashCode;
}
