package com.devondeck.backend.controller;

import com.devondeck.backend.entity.Application;
import com.devondeck.backend.repository.*;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.security.Principal;
import java.time.LocalDateTime;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

// DEV-6 : le développeur connecté postule aux offres et consulte ses candidatures
@RestController
@RequestMapping("/api/applications")
@Transactional(readOnly = true)
public class ApplicationController {

    private final ApplicationRepository applications;
    private final JobRepository jobs;
    private final UserRepository users;
    private final DeveloperCvRepository cvs;

    public ApplicationController(ApplicationRepository applications, JobRepository jobs,
                                 UserRepository users, DeveloperCvRepository cvs) {
        this.applications = applications;
        this.jobs = jobs;
        this.users = users;
        this.cvs = cvs;
    }

    public record ApplyRequest(@NotNull Long jobId, @Size(max = 3000) String coverLetter) {}

    public record ApplicationView(Long id, Long jobId, String jobTitle, String companyName,
                                  String status, LocalDateTime appliedAt) {}

    private ApplicationView view(Application a) {
        return new ApplicationView(a.getId(), a.getJob().getId(), a.getJob().getTitle(),
                a.getJob().getRecruiter().getCompanyName(), a.getStatus(), a.getAppliedAt());
    }

    @GetMapping("/mine")
    public List<ApplicationView> mine(Principal principal) {
        return applications.findByApplicantIdOrderByAppliedAtDesc(Long.parseLong(principal.getName()))
                .stream().map(this::view).toList();
    }

    @PostMapping
    @Transactional
    public ApplicationView apply(@Valid @RequestBody ApplyRequest body, Principal principal) {
        long userId = Long.parseLong(principal.getName());

        var job = jobs.findById(body.jobId())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Job not found."));

        // Il faut un CV enregistré (PDF ou texte) avant de postuler
        boolean hasCv = cvs.findById(userId)
                .map(cv -> cv.document != null || (cv.summary != null && !cv.summary.isBlank()))
                .orElse(false);
        if (!hasCv) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                    "Add your CV in \"My CV\" before applying.");
        }

        if (applications.existsByJobIdAndApplicantId(job.getId(), userId)) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "You already applied to this job.");
        }

        Application a = new Application();
        a.setJob(job);
        a.setApplicant(users.findById(userId).orElseThrow());
        a.setCoverLetter(body.coverLetter());
        return view(applications.save(a));
    }
}