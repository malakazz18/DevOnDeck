package com.devondeck.backend.repository;
import com.devondeck.backend.entity.Recruiter;
import org.springframework.data.jpa.repository.JpaRepository;
public interface RecruiterRepository extends JpaRepository<Recruiter, Long> {
    java.util.Optional<Recruiter> findByUserId(Long userId);
}