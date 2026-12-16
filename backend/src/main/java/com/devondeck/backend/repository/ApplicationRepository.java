
package com.devondeck.backend.repository;

import com.devondeck.backend.entity.Application;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface ApplicationRepository extends JpaRepository<Application, Long> {

    boolean existsByJobIdAndApplicantId(Long jobId, Long applicantId);

    List<Application> findByApplicantIdOrderByAppliedAtDesc(Long applicantId);

    long countByJobId(Long jobId);

    void deleteByJobId(Long jobId);

    long countByJob_Recruiter_Id(Long recruiterId);

    long countByJob_Recruiter_IdAndStatus(
        Long recruiterId,
        String status
    );

    List<Application> findTop5ByJob_Recruiter_IdOrderByAppliedAtDesc(
        Long recruiterId
    );
}
