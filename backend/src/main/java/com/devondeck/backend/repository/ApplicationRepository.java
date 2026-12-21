
package com.devondeck.backend.repository;

import com.devondeck.backend.entity.Application;
import org.springframework.data.domain.Limit;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;

public interface ApplicationRepository extends JpaRepository<Application, Long> {

    boolean existsByJobIdAndApplicantId(Long jobId, Long applicantId);

    boolean existsByOfferIdAndApplicantId(Long offerId, Long applicantId);

    List<Application> findByApplicantIdOrderByAppliedAtDesc(Long applicantId);

    long countByJobId(Long jobId);

    void deleteByJobId(Long jobId);

    String FOR_RECRUITER = """
            from Application a left join a.job j left join a.offer o
            where (j.recruiter.id = :profileId or o.recruiterId = :userId)
            """;

    @Query("select count(a) " + FOR_RECRUITER + " and (:status is null or a.status = :status)")
    long countForRecruiter(Long profileId, Long userId, String status);

    @Query("select a " + FOR_RECRUITER + " order by a.appliedAt desc, a.id desc")
    List<Application> recentForRecruiter(Long profileId, Long userId, Limit limit);


    // Gestion des candidatures - Recruteur

    // Récupérer toutes les candidatures du recruteur
    @Query("select a " + FOR_RECRUITER
            + " order by a.appliedAt desc, a.id desc")
    List<Application> findAllForRecruiter(
            @Param("profileId") Long profileId,
            @Param("userId") Long userId
    );

    // Récupérer une candidature appartenant au recruteur
    @Query("select a " + FOR_RECRUITER
            + " and a.id = :applicationId")
    Optional<Application> findByIdForRecruiter(
            @Param("profileId") Long profileId,
            @Param("userId") Long userId,
            @Param("applicationId") Long applicationId
    );
}
