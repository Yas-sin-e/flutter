package org.isetn.repository;

import java.util.List;

import org.isetn.entities.Absence;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface AbsenceRepository extends JpaRepository<Absence, Integer> {
    boolean existsByEtudiantId(Integer etudiantId);
    boolean existsByMatiereCodMat(String codMat);
    List<Absence> findByEtudiantId(Integer id);

    @Query(value = "select m.int_mat ,sum(a.nha) as nb_total from absence a join matiere m on a.matiere_cod_mat=m.cod_mat group by m.cod_mat,m.int_mat order by nb_total desc  3",nativeQuery = true)
    List<Object[]> findtop3modules();


    @Query("SELECT a.matiere.codMat as matiere, SUM(a.nha) as totalNha FROM Absence a WHERE a.etudiant.id = :etudiantId GROUP BY a.matiere.codMat")
    List<Object[]> findTotalNhaByEtudiant(@Param("etudiantId") Integer etudiantId);
}
