package org.isetn.entities;

import javax.persistence.Column;
import javax.persistence.Entity;
import javax.persistence.Id;
import javax.persistence.Table;

import lombok.Data;
import lombok.NoArgsConstructor;

@Data
@NoArgsConstructor
@Entity
@Table(name = "matiere")
public class Matiere {
    @Id
    private String codMat;

    private String intMat;
    private String description;

    @Column(nullable = true)
    private Double coef = 2.0; // Default coefficient

    @Column(nullable = true)
    private String type = "COURS"; // "ATELIER", "COURS", "MIXTE"

    public Matiere(String codMat, String intMat, String description) {
        this.codMat = codMat;
        this.intMat = intMat;
        this.description = description;
        this.coef = 2.0;
        this.type = "COURS";
    }

    public Matiere(String codMat, String intMat, String description, Double coef, String type) {
        this.codMat = codMat;
        this.intMat = intMat;
        this.description = description;
        this.coef = coef != null ? coef : 2.0;
        this.type = type != null ? type : "COURS";
    }

    public double getCoef() {
        return coef != null ? coef : 2.0;
    }
}
