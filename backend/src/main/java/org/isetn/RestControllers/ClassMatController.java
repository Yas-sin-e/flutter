package org.isetn.RestControllers;

import java.util.List;

import org.isetn.entities.ClassMat;
import org.isetn.repository.ClassMatRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.CrossOrigin;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RestController;

/** ClassMat(codClass, codMat, coef, chsm): coefficients of the subjects of a class. */
@CrossOrigin("*")
@RestController
public class ClassMatController {

    @Autowired
    private ClassMatRepository classMatRepository;

    @GetMapping("/classmats/classe/{codClass}")
    public List<ClassMat> getByClasse(@PathVariable Integer codClass) {
        return classMatRepository.findByClasseCodClass(codClass);
    }
}
