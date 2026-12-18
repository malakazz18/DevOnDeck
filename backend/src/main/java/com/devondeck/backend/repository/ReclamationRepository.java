package com.devondeck.backend.repository;

import com.devondeck.backend.entity.Reclamation;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface ReclamationRepository extends JpaRepository<Reclamation, Long> {
    List<Reclamation> findAllByOrderByCreatedAtDesc();
    long countByStatus(Reclamation.Status status);
}
