class Matiere {
  String codMat;
  String intMat;
  String description;
  double coef;
  String type; // "ATELIER", "COURS", "MIXTE"

  Matiere({
    required this.codMat,
    required this.intMat,
    required this.description,
    this.coef = 2.0,
    this.type = "COURS",
  });

  factory Matiere.fromMap(Map<String, dynamic> map) => Matiere(
        codMat: map["codMat"] ?? "",
        intMat: map["intMat"] ?? "",
        description: map["description"] ?? "",
        coef: (map["coef"] ?? 2.0).toDouble(),
        type: map["type"] ?? (map["isAtelier"] == true ? "ATELIER" : "COURS"),
      );

  Map<String, dynamic> toMap() => {
        "codMat": codMat,
        "intMat": intMat,
        "description": description,
        "coef": coef,
        "type": type,
      };

  @override
  bool operator ==(Object other) => other is Matiere && other.codMat == codMat;

  @override
  int get hashCode => codMat.hashCode;
}
