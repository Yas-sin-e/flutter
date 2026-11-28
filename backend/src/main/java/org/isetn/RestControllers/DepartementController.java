package org.isetn.RestControllers;

import java.util.List;

import org.isetn.entities.Departement;
import org.isetn.repository.DepartementRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.CrossOrigin;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;

@CrossOrigin("*")
@RestController
public class DepartementController {

    @Autowired
    private DepartementRepository departementRepository;

    @GetMapping("/departements")
    public List<Departement> getAll() {
        return departementRepository.findAll();
    }

    @PostMapping("/departements")
    public Departement add(@RequestBody Departement d) {
        d.setCodDept(null);
        return departementRepository.save(d);
    }
}
