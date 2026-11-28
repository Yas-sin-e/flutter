package org.isetn.RestControllers;

import java.util.HashMap;
import java.util.ArrayList;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;
import java.util.List;
import java.util.Map;

import org.isetn.entities.ClassMat;
import org.isetn.entities.Etudiant;
import org.isetn.entities.Matiere;
import org.isetn.entities.Note;
import org.isetn.repository.ClassMatRepository;
import org.isetn.repository.EtudiantRepository;
import org.isetn.repository.MatiereRepository;
import org.isetn.repository.NoteRepository;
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
public class NoteController {

    @Autowired
    private NoteRepository noteRepository;

    @Autowired
    private EtudiantRepository etudiantRepository;

    @Autowired
    private MatiereRepository matiereRepository;

    @Autowired
    private ClassMatRepository classMatRepository;

    @GetMapping("/notes")
    public List<Note> getAll() {
        return noteRepository.findAll();
    }

    @GetMapping("/notes/etudiant/{etudiantId}")
    public List<Note> getByEtudiant(@PathVariable Integer etudiantId) {
        return noteRepository.findByEtudiantId(etudiantId);
    }

    @GetMapping("/notes/moyenne-generale/{etudiantId}")
    public Map<String, Object> getMoyenneGenerale(@PathVariable Integer etudiantId) {
        Double moyenne = etudiantRepository.findById(etudiantId).map(this::moyenneGenerale).orElse(null);
        return Map.of("moyenneGenerale", moyenne != null ? moyenne : 0.0);
    }


    @GetMapping("/notes/moyennes/classe/{codClass}")
    public List<Object[]> getMoyennesClasse(@PathVariable Integer codClass) {
        List<Object[]> result = new ArrayList<>();
        for (Etudiant e : etudiantRepository.findByClasseCodClass(codClass)) {
            result.add(new Object[] { e.getNom(), e.getPrenom(), moyenneGenerale(e) });
        }
        return result;
    }

    /** Sum(coef x average) / Sum(coef), with the ClassMat coefficients of the student's class. */
    private Double moyenneGenerale(Etudiant e) {
        Map<String, Double> coefs = new HashMap<>();
        if (e.getClasse() != null) {
            for (ClassMat cm : classMatRepository.findByClasseCodClass(e.getClasse().getCodClass())) {
                if (cm.getMatiere() != null) coefs.put(cm.getMatiere().getCodMat(), cm.getCoef());
            }
        }
        double total = 0.0;
        double totalCoefs = 0.0;
        for (Note n : noteRepository.findByEtudiantId(e.getId())) {
            if (n.getMatiere() == null) continue;
            double coef = coefs.getOrDefault(n.getMatiere().getCodMat(), n.getMatiere().getCoef());
            total += n.getMoyenne() * coef;
            totalCoefs += coef;
        }
        if (totalCoefs == 0) return null;
        return Math.round(total / totalCoefs * 100.0) / 100.0;
    }

    @PostMapping("/notes")
    public Note save(@RequestBody Note n) {
        n.setId(null);
        return store(n);
    }

    private Note store(Note n) {
        if (n.getEtudiant() == null || n.getEtudiant().getId() == null
                || n.getMatiere() == null || n.getMatiere().getCodMat() == null) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Student and subject are required");
        }
        n.setEtudiant(etudiantRepository.findById(n.getEtudiant().getId())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.BAD_REQUEST, "Unknown student")));
        n.setMatiere(matiereRepository.findById(n.getMatiere().getCodMat())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.BAD_REQUEST, "Unknown subject")));
        for (double v : new double[] {n.getTp1(), n.getTp2(), n.getDs(), n.getExamen()}) {
            if (!(v >= 0 && v <= 20)) {
                throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Grades must be between 0 and 20");
            }
        }
        // Note(NCE, codMat): only one note per student and subject.
        Integer id = n.getId();
        boolean duplicate = noteRepository
                .findByEtudiantIdAndMatiereCodMat(n.getEtudiant().getId(), n.getMatiere().getCodMat())
                .stream().anyMatch(o -> !o.getId().equals(id));
        if (duplicate) {
            throw new ResponseStatusException(HttpStatus.CONFLICT,
                    "This student already has a note for this subject");
        }
        n.updateMoyenne();
        return noteRepository.save(n);
    }

    @PutMapping("/notes")
    public Note updateWithoutId(@RequestBody Note n) {
        if (n.getId() == null) throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Missing id");
        return updateWithId(n.getId(), n);
    }

    @PutMapping("/notes/{id}")
    public Note updateWithId(@PathVariable Integer id, @RequestBody Note n) {
        if (!noteRepository.existsById(id)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Note not found");
        }
        n.setId(id);
        return store(n);
    }

    @DeleteMapping("/notes/{id}")
    public void delete(@PathVariable Integer id) {
        if (!noteRepository.existsById(id)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Note not found");
        }
        noteRepository.deleteById(id);
    }
}
