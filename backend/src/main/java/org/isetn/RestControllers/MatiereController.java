package org.isetn.RestControllers;

import org.springframework.transaction.annotation.Transactional;
import org.isetn.entities.Note;
import org.isetn.repository.*;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;
import java.util.List;

import org.isetn.entities.Matiere;
import org.isetn.repository.MatiereRepository;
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
public class MatiereController {

    @Autowired
    private MatiereRepository matiereRepository;

    @Autowired
    private NoteRepository noteRepository;

    @Autowired
    private AbsenceRepository absenceRepository;

    @Autowired
    private ClassMatRepository classMatRepository;

    @GetMapping("/matieres")
    public List<Matiere> getAll() {
        return matiereRepository.findAll();
    }

    @PostMapping("/matieres")
    public Matiere add(@RequestBody Matiere m) {
        check(m);
        if (matiereRepository.existsById(m.getCodMat())) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "This subject code already exists");
        }
        return matiereRepository.save(m);
    }

    @Transactional
    @PutMapping("/matieres")
    public Matiere update(@RequestBody Matiere m) {
        check(m);
        return updateWithId(m.getCodMat(), m);
    }

    @Transactional
    @PutMapping("/matieres/{codMat}")
    public Matiere updateWithId(@PathVariable String codMat, @RequestBody Matiere m) {
        if (!matiereRepository.existsById(codMat)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Subject not found");
        }
        m.setCodMat(codMat);
        check(m);
        Matiere saved = matiereRepository.save(m);
        // The type may have changed: stored averages must follow.
        List<Note> notes = noteRepository.findByMatiereCodMat(codMat);
        notes.forEach(Note::updateMoyenne);
        noteRepository.saveAll(notes);
        return saved;
    }

    @Transactional
    @DeleteMapping("/matieres/{codMat}")
    public void delete(@PathVariable String codMat) {
        if (!matiereRepository.existsById(codMat)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Subject not found");
        }
        if (noteRepository.existsByMatiereCodMat(codMat) || absenceRepository.existsByMatiereCodMat(codMat)) {
            throw new ResponseStatusException(HttpStatus.CONFLICT,
                    "This subject is still used by notes or absences");
        }
        classMatRepository.deleteAll(classMatRepository.findByMatiereCodMat(codMat));
        matiereRepository.deleteById(codMat);
    }

    private void check(Matiere m) {
        if (m.getCodMat() == null || m.getCodMat().isBlank()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Subject code is required");
        }
        if (m.getCoef() <= 0) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Coefficient must be positive");
        }
    }
}
