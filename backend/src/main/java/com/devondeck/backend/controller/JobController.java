
package com.devondeck.backend.controller;

import com.devondeck.backend.dto.JobRequest;
import com.devondeck.backend.entity.Job;
import com.devondeck.backend.entity.Recruiter;
import com.devondeck.backend.repository.JobRepository;
import com.devondeck.backend.repository.RecruiterRepository;

import org.springframework.web.bind.annotation.*;
import org.springframework.http.ResponseEntity;
import com.devondeck.backend.dto.JobResponse;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@RestController
@RequestMapping("/api/jobs")
@CrossOrigin(origins = "http://localhost:5173")
public class JobController {

    private final JobRepository jobRepository;
    private final RecruiterRepository recruiterRepository;

    public JobController(
            JobRepository jobRepository,
            RecruiterRepository recruiterRepository) {
        this.jobRepository = jobRepository;
        this.recruiterRepository = recruiterRepository;
    }

    // Recuperer toutes les offres
@GetMapping
@Transactional(readOnly = true)
public List<JobResponse> getAllJobs() {

    return jobRepository.findAll()
            .stream()
            .map(job -> new JobResponse(
                    job.getId(),
                    job.getTitle(),
                    job.getDescription(),
                    job.getLocation(),
                    job.getWorkMode(),
                    job.getContractType(),
                    job.getRequiredSkills(),
                    job.getPostedAt(),
                    job.getRecruiter().getCompanyName(),
                    job.getRecruiter().getUser().getId()
            ))
            .toList();
}

    // Recuperer les offres d'un recruteur
    @GetMapping("/recruiter/{recruiterId}")
    public List<Job> getJobsByRecruiter(@PathVariable Long recruiterId) {
        return jobRepository.findByRecruiterId(recruiterId);
    }

    // Publier une nouvelle offre
    @PostMapping
    public ResponseEntity<?> createJob(@RequestBody JobRequest request) {

        Recruiter recruiter = recruiterRepository.findById(request.recruiterId())
                .orElse(null);

        if (recruiter == null) {
            return ResponseEntity.badRequest().body("Recruteur introuvable");
        }

        Job job = new Job();
        job.setTitle(request.title());
        job.setDescription(request.description());
        job.setLocation(request.location());
        job.setWorkMode(request.workMode());
        job.setContractType(request.contractType());
        job.setRequiredSkills(request.requiredSkills());
        job.setRecruiter(recruiter);

        Job savedJob = jobRepository.save(job);

        return ResponseEntity.ok(savedJob);
    }
}

