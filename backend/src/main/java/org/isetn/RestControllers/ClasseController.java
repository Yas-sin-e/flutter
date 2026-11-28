package org.isetn.RestControllers;

import org.springframework.transaction.annotation.Transactional;
import org.isetn.repository.*;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;
import java.util.List;

import org.isetn.entities.Classe;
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
public class ClasseController {

    @Autowired
    private ClasseRepository classeRepository;

    @Autowired
    private EtudiantRepository etudiantRepository;

    @Autowired
    private DepartementRepository departementRepository;

    @Autowired
    private ClassMatRepository classMatRepository;

    @GetMapping("/classes")
    public List<Classe> getAll() {
        List<Classe> classes = classeRepository.findAll();
        for (Classe c : classes) {
            if (c.getCodClass() != null) {
                int count = etudiantRepository.findByClasseCodClass(c.getCodClass()).size();
                c.setNbreEtud(count);
            }
        }
        return classes;
    }

    /** Recomputes and stores the nbreEtud column of every class. */
    @PutMapping("/classes/update-counts")
    public List<Classe> updateCounts() {
        return classeRepository.saveAll(getAll());
    }

    @PostMapping("/classes")
    public Classe save(@RequestBody Classe c) {
        c.setCodClass(null);
        return store(c);
    }

    private Classe store(Classe c) {
        if (c.getNomClass() == null || c.getNomClass().isBlank()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Class name is required");
        }
        if (c.getDepartement() != null && c.getDepartement().getCodDept() != null) {
            c.setDepartement(departementRepository.findById(c.getDepartement().getCodDept())
                    .orElseThrow(() -> new ResponseStatusException(HttpStatus.BAD_REQUEST, "Unknown department")));
        } else {
            c.setDepartement(null);
        }
        c.setNbreEtud(c.getCodClass() == null ? 0
                : etudiantRepository.findByClasseCodClass(c.getCodClass()).size());
        return classeRepository.save(c);
    }

    @PutMapping("/classes")
    public Classe updateWithoutId(@RequestBody Classe c) {
        if (c.getCodClass() == null) throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Missing id");
        return updateWithId(c.getCodClass(), c);
    }

    @PutMapping("/classes/{id}")
    public Classe updateWithId(@PathVariable Integer id, @RequestBody Classe c) {
        Classe old = classeRepository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Class not found"));
        c.setCodClass(id);
        // Keep the department when the client does not send it.
        if (c.getDepartement() == null) c.setDepartement(old.getDepartement());
        return store(c);
    }

    @Transactional
    @DeleteMapping("/classes/{id}")
    public void delete(@PathVariable Integer id) {
        if (!classeRepository.existsById(id)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Class not found");
        }
        if (etudiantRepository.existsByClasseCodClass(id)) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "This class still has students");
        }
        classMatRepository.deleteAll(classMatRepository.findByClasseCodClass(id));
        classeRepository.deleteById(id);
    }
}
