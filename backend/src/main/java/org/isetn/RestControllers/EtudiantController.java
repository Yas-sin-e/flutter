package org.isetn.RestControllers;

import org.isetn.repository.*;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;
import java.util.List;

import org.isetn.entities.Classe;
import org.isetn.entities.Etudiant;
import org.isetn.repository.ClasseRepository;
import org.isetn.repository.EtudiantRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.CrossOrigin;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;

@CrossOrigin("*")
@RestController
public class EtudiantController {

    @Autowired
    private EtudiantRepository etudiantRepository;

    @Autowired
    private ClasseRepository classeRepository;

    @Autowired
    private NoteRepository noteRepository;

    @Autowired
    private AbsenceRepository absenceRepository;

    @GetMapping("/etudiants")
    public List<Etudiant> getAll() {
        return etudiantRepository.findAll();
    }

    @GetMapping("/etudiants/classe/{codClass}")
    public List<Etudiant> getByClasse(@PathVariable Integer codClass) {
        return etudiantRepository.findByClasseCodClass(codClass);
    }

    @PostMapping("/etudiants")
    public Etudiant save(@RequestBody Etudiant e) {
        e.setId(null);
        return store(e);
    }

    private Etudiant store(Etudiant e) {
        if (e.getNom() == null || e.getNom().isBlank() || e.getPrenom() == null || e.getPrenom().isBlank()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Last name and first name are required");
        }
        if (e.getClasse() != null && e.getClasse().getCodClass() != null) {
            Classe c = classeRepository.findById(e.getClasse().getCodClass())
                    .orElseThrow(() -> new ResponseStatusException(HttpStatus.BAD_REQUEST, "Unknown class"));
            e.setClasse(c);
        }
        Etudiant saved = etudiantRepository.save(e);
        refreshCount(saved.getClasse());
        return saved;
    }

    @PutMapping("/etudiants")
    public Etudiant updateWithoutId(@RequestBody Etudiant e) {
        if (e.getId() == null) throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Missing id");
        return updateWithId(e.getId(), e);
    }

    @PutMapping("/etudiants/{id}")
    public Etudiant updateWithId(@PathVariable Integer id, @RequestBody Etudiant e) {
        Etudiant old = etudiantRepository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Student not found"));
        Classe oldClasse = old.getClasse();
        e.setId(id);
        // Keep the fields the client does not send.
        if (e.getDateNais() == null) e.setDateNais(old.getDateNais());
        if (e.getLieuNais() == null) e.setLieuNais(old.getLieuNais());
        if (e.getFormation() == null) e.setFormation(old.getFormation());
        if (e.getClasse() == null) e.setClasse(oldClasse);
        Etudiant saved = store(e);
        refreshCount(oldClasse); // the student may have left this class
        return saved;
    }

    @DeleteMapping("/etudiants/{id}")
    public void delete(@PathVariable Integer id) {
        Etudiant e = etudiantRepository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Student not found"));
        if (noteRepository.existsByEtudiantId(id) || absenceRepository.existsByEtudiantId(id)) {
            throw new ResponseStatusException(HttpStatus.CONFLICT,
                    "This student still has notes or absences");
        }
        etudiantRepository.deleteById(id);
        refreshCount(e.getClasse());
    }

    private void refreshCount(Classe c) {
        if (c == null || c.getCodClass() == null) return;
        classeRepository.findById(c.getCodClass()).ifPresent(cl -> {
            cl.setNbreEtud(etudiantRepository.findByClasseCodClass(cl.getCodClass()).size());
            classeRepository.save(cl);
        });
    }
}
