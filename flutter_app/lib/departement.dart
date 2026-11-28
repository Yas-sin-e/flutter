class Departement {
  int? codDept;
  String nomDept;

  Departement({this.codDept, required this.nomDept});

  factory Departement.fromMap(Map<String, dynamic> map) => Departement(
        codDept: map["codDept"],
        nomDept: map["nomDept"] ?? "",
      );

  Map<String, dynamic> toMap() => {
        "codDept": codDept,
        "nomDept": nomDept,
      };

  @override
  bool operator ==(Object other) =>
      other is Departement && other.codDept == codDept;

  @override
  int get hashCode => codDept.hashCode;
}
