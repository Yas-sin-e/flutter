package org.isetn.repository;

import java.util.List;

import org.isetn.entities.Note;
import org.springframework.data.jpa.repository.JpaRepository;

public interface NoteRepository extends JpaRepository<Note, Integer> {
    List<Note> findByEtudiantIdAndMatiereCodMat(Integer etudiantId, String codMat);
    boolean existsByEtudiantId(Integer etudiantId);
    boolean existsByMatiereCodMat(String codMat);
    List<Note> findByMatiereCodMat(String codMat);
    List<Note> findByEtudiantId(Integer etudiantId);
}
