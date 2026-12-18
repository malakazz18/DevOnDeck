package com.devondeck.backend.repository;

import com.devondeck.backend.model.JobOffer;
import com.devondeck.backend.model.OfferStatus;
import java.time.LocalDate;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface JobOfferRepository extends JpaRepository<JobOffer, Long> {
    List<JobOffer> findByRecruiterIdOrderByCreatedAtDesc(Long recruiterId);
    List<JobOffer> findByStatusOrderByCreatedAtDesc(OfferStatus status);
    long countByStatus(OfferStatus status);

    @Query("""
            select count(o) from JobOffer o
            where o.recruiterId = :userId and o.status = com.devondeck.backend.model.OfferStatus.PUBLISHED
              and (o.deadline is null or o.deadline >= :today)
            """)
    long countActiveOffers(Long userId, LocalDate today);
}
