package org.isetn.RestControllers;

import java.util.List;

import org.isetn.entities.Formation;
import org.isetn.repository.FormationRepository;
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
public class FormationController {

    @Autowired
    private FormationRepository formationRepository;

    @GetMapping("/formations")
    public List<Formation> getAll() {
        return formationRepository.findAll();
    }

    @PostMapping("/formations")
    public Formation add(@RequestBody Formation f) {
        f.setId(null);
        return formationRepository.save(f);
    }

    @PutMapping("/formations/{id}")
    public Formation update(@PathVariable Integer id, @RequestBody Formation f) {
        f.setId(id);
        return formationRepository.save(f);
    }

    @DeleteMapping("/formations/{id}")
    public void delete(@PathVariable Integer id) {
        formationRepository.deleteById(id);
    }
}
