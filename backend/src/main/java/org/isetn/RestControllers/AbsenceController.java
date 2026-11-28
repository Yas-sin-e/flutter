package org.isetn.RestControllers;

import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

import org.isetn.entities.Absence;
import org.isetn.entities.Etudiant;
import org.isetn.entities.Matiere;
import org.isetn.repository.AbsenceRepository;
import org.isetn.repository.EtudiantRepository;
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
public class AbsenceController {

    @Autowired
    private AbsenceRepository absenceRepository;

    @Autowired
    private EtudiantRepository etudiantRepository;

    @Autowired
    private MatiereRepository matiereRepository;


    @GetMapping("/absences/top-modules")
    public List<Object[]> getTopModules() {
        return absenceRepository.findtop3modules();
    }

    @GetMapping("/absences")
    public List<Absence> getAll() {
        return absenceRepository.findAll();
    }

    @GetMapping("/absences/etudiant/{etudiantId}")
    public List<Absence> getByEtudiant(@PathVariable Integer etudiantId) {
        return absenceRepository.findByEtudiantId(etudiantId);
    }

    @GetMapping("/absences/summary/{etudiantId}")
    public List<Map<String, Object>> getSummaryByEtudiant(@PathVariable Integer etudiantId) {
        List<Object[]> results = absenceRepository.findTotalNhaByEtudiant(etudiantId);
        return results.stream().map(row -> Map.of(
            "codMat", row[0] != null ? row[0] : "",
            "totalNha", row[1] != null ? row[1] : 0.0
        )).collect(Collectors.toList());
    }




    @PostMapping("/absences")
    public Absence save(@RequestBody Absence a) {
        a.setId(null);
        return store(a);
    }

    private Absence store(Absence a) {
        if (a.getEtudiant() == null || a.getEtudiant().getId() == null
                || a.getMatiere() == null || a.getMatiere().getCodMat() == null) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Student and subject are required");
        }
        a.setEtudiant(etudiantRepository.findById(a.getEtudiant().getId())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.BAD_REQUEST, "Unknown student")));
        a.setMatiere(matiereRepository.findById(a.getMatiere().getCodMat())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.BAD_REQUEST, "Unknown subject")));
        if (a.getDateA() == null || !(a.getNha() >= 1.5)) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Date is required and NHA must be at least 1.5");
        }
        return absenceRepository.save(a);
    }

    @PutMapping("/absences")
    public Absence updateWithoutId(@RequestBody Absence a) {
        if (a.getId() == null) throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Missing id");
        return updateWithId(a.getId(), a);
    }

    @PutMapping("/absences/{id}")
    public Absence updateWithId(@PathVariable Integer id, @RequestBody Absence a) {
        if (!absenceRepository.existsById(id)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Absence not found");
        }
        a.setId(id);
        return store(a);
    }

    @DeleteMapping("/absences/{id}")
    public void delete(@PathVariable Integer id) {
        if (!absenceRepository.existsById(id)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Absence not found");
        }
        absenceRepository.deleteById(id);
    }
}
