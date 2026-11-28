package org.isetn;

import java.time.LocalDate;
import java.util.List;

import org.isetn.entities.Absence;
import org.isetn.entities.ClassMat;
import org.isetn.entities.Classe;
import org.isetn.entities.Departement;
import org.isetn.entities.Etudiant;
import org.isetn.entities.Formation;
import org.isetn.entities.Matiere;
import org.isetn.entities.Note;
import org.isetn.entities.User;
import org.isetn.repository.AbsenceRepository;
import org.isetn.repository.ClassMatRepository;
import org.isetn.repository.ClasseRepository;
import org.isetn.repository.DepartementRepository;
import org.isetn.repository.EtudiantRepository;
import org.isetn.repository.FormationRepository;
import org.isetn.repository.MatiereRepository;
import org.isetn.repository.NoteRepository;
import org.isetn.repository.UserRepository;
import org.springframework.boot.CommandLineRunner;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.context.annotation.Bean;

@SpringBootApplication
public class ScolA7Application {

    public static void main(String[] args) {
        SpringApplication.run(ScolA7Application.class, args);
    }

    /** Sample data inserted only when the tables are empty. */
    @Bean
    CommandLineRunner init(
            UserRepository users,
            ClasseRepository classes,
            FormationRepository formations,
            DepartementRepository departements,
            EtudiantRepository etudiants,
            MatiereRepository matieres,
            AbsenceRepository absences,
            NoteRepository notes,
            ClassMatRepository classMats) {
        return args -> {
            if (users.count() == 0) {
                users.save(new User(null, "admin@gmail.com", "admin"));
                users.save(new User(null, "yassine@gmail.com", "yassine"));
            }
            // The rest is created once, in an empty database.
            if (departements.count() > 0) return;

            Departement ti = departements.save(new Departement(null, "TI - Technologies de l'Informatique"));
            departements.save(new Departement(null, "RSI - Networks & Systems"));

            Classe c31 = classes.save(new Classe(null, "DSI31", 0, ti));
            Classe c32 = classes.save(new Classe(null, "DSI32", 0, ti));
            Classe c33 = classes.save(new Classe(null, "DSI33", 0, ti));

            Formation f = formations.save(new Formation(null, "Flutter", 30));
            formations.save(new Formation(null, "Spring Boot", 40));

            Etudiant e1 = etudiants.save(new Etudiant(null, "Ben Yassine", "Mohamed", LocalDate.of(2003, 5, 12), "Tunis", c33, f));
            Etudiant e2 = etudiants.save(new Etudiant(null, "Trabelsi", "Amine", LocalDate.of(2003, 9, 3), "Sousse", c33, f));
            Etudiant e3 = etudiants.save(new Etudiant(null, "Gharbi", "Mariem", LocalDate.of(2004, 1, 20), "Sfax", c31, f));
            for (Classe c : List.of(c31, c32, c33)) {
                c.setNbreEtud(etudiants.findByClasseCodClass(c.getCodClass()).size());
                classes.save(c);
            }

            Matiere afcp = matieres.save(new Matiere("AFCP", "Atelier Framework Cross-Platform", "Flutter & Mobile", 3.0, "ATELIER"));
            Matiere soa = matieres.save(new Matiere("SOA", "Service Oriented Architecture", "Web Services", 2.0, "COURS"));
            Matiere bd = matieres.save(new Matiere("BD", "Bases de Données Avancées", "SQL & NoSQL", 3.0, "MIXTE"));
            Matiere web = matieres.save(new Matiere("WEB", "Développement Web Avancé", "Angular & Spring Boot", 3.0, "MIXTE"));
            Matiere si = matieres.save(new Matiere("SI", "Sécurité Informatique", "Cryptographie & Réseaux", 1.5, "COURS"));
            Matiere gl = matieres.save(new Matiere("GL", "Génie Logiciel", "UML & Agile", 2.0, "COURS"));
            Matiere proj = matieres.save(new Matiere("PROJ", "Formation Projet PFE", "PFE ISET", 4.0, "ATELIER"));
            Matiere ang = matieres.save(new Matiere("ANG", "Anglais Technique", "Professional English", 1.0, "COURS"));

            // ClassMat(codClass, codMat, coef, chsm): 15 hours per coefficient point.
            for (Classe c : List.of(c31, c32, c33)) {
                for (Matiere m : List.of(afcp, soa, bd, web, si, gl, proj, ang)) {
                    classMats.save(new ClassMat(null, m.getCoef(), m.getCoef() * 15, m, c));
                }
            }

            absences.save(new Absence(null, LocalDate.of(2026, 11, 3), 1.5, e1, afcp));
            absences.save(new Absence(null, LocalDate.of(2026, 11, 5), 3.0, e1, soa));
            absences.save(new Absence(null, LocalDate.of(2026, 11, 10), 1.5, e1, si));
            absences.save(new Absence(null, LocalDate.of(2026, 11, 10), 1.5, e2, si));
            absences.save(new Absence(null, LocalDate.of(2026, 11, 12), 3.0, e2, web));
            absences.save(new Absence(null, LocalDate.of(2026, 11, 17), 1.5, e3, bd));

            // Note(NCE, codMat, TP1, TP2, DS, Examen): 0 when the grade does not apply to the subject type.
            List<Note> list = List.of(
                    new Note(null, 15, 16, 0, 0, 0, e1, afcp),
                    new Note(null, 0, 0, 13, 13.5, 0, e1, soa),
                    new Note(null, 14, 15, 14.5, 15, 0, e1, bd),
                    new Note(null, 16, 17, 16.5, 17, 0, e1, web),
                    new Note(null, 0, 0, 13.5, 14, 0, e1, si),
                    new Note(null, 0, 0, 15, 16, 0, e1, gl),
                    new Note(null, 17, 18, 0, 0, 0, e1, proj),
                    new Note(null, 0, 0, 13, 14, 0, e1, ang),
                    new Note(null, 12, 13, 0, 0, 0, e2, afcp),
                    new Note(null, 0, 0, 11, 12, 0, e2, ang),
                    new Note(null, 14, 14, 0, 0, 0, e3, afcp),
                    new Note(null, 0, 0, 15, 13, 0, e3, ang));
            list.forEach(Note::updateMoyenne);
            notes.saveAll(list);
        };
    }
}
