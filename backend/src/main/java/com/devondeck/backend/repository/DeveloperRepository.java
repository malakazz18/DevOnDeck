package com.devondeck.backend.repository;
import com.devondeck.backend.entity.Developer;
import org.springframework.data.jpa.repository.JpaRepository;
public interface DeveloperRepository extends JpaRepository<Developer, Long> {
    java.util.Optional<Developer> findByUserId(Long userId);
}

