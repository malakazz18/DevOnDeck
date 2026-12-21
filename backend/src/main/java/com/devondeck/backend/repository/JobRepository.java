
package com.devondeck.backend.repository;

import com.devondeck.backend.entity.Job;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface JobRepository extends JpaRepository<Job, Long> {

    // Retrieve all jobs belonging to a recruiter
    List<Job> findByRecruiterId(Long recruiterId);

    long countByRecruiter_Id(Long recruiterId);
}
