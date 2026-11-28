package org.isetn.entities;

import javax.persistence.Entity;
import javax.persistence.GeneratedValue;
import javax.persistence.GenerationType;
import javax.persistence.Id;
import javax.persistence.ManyToOne;
import javax.persistence.Table;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@NoArgsConstructor
@AllArgsConstructor
@Entity
@Table(name = "note")
public class Note {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Integer id;

    private double tp1;
    private double tp2;
    private double ds;
    private double examen; // Replaced dc with examen
    private double moyenne; // Calculated moyenne

    @ManyToOne
    private Etudiant etudiant;

    @ManyToOne
    private Matiere matiere;

    /** Recomputes the average according to the subject type (same formula as note.dart). */
    public void updateMoyenne() {
        String type = matiere != null && matiere.getType() != null ? matiere.getType().toUpperCase() : "COURS";
        double tp = (tp1 + tp2) / 2.0;
        double cours = ds * 0.4 + examen * 0.6;
        double m;
        switch (type) {
            case "ATELIER": m = tp; break;
            case "MIXTE": m = tp * 0.4 + cours * 0.6; break;
            default: m = cours;
        }
        moyenne = Math.round(m * 100.0) / 100.0;
    }
}
