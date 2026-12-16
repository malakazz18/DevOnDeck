
package com.devondeck.backend.controller;

import com.devondeck.backend.entity.Application;
import com.devondeck.backend.repository.ApplicationRepository;
import com.devondeck.backend.repository.JobRepository;
import com.devondeck.backend.repository.RecruiterRepository;

import java.security.Principal;
import java.time.LocalDateTime;
import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/recruiter/dashboard")
@Transactional(readOnly = true)
public class RecruiterDashboardController {

    private final RecruiterRepository recruiters;
    private final JobRepository jobs;
    private final ApplicationRepository applications;

    public RecruiterDashboardController(
            RecruiterRepository recruiters,
            JobRepository jobs,
            ApplicationRepository applications) {
        this.recruiters = recruiters;
        this.jobs = jobs;
        this.applications = applications;
    }

    public record RecentApplication(
            Long id,
            String firstName,
            String lastName,
            String jobTitle,
            String status,
            LocalDateTime appliedAt
    ) {}

    public record DashboardView(
            String companyName,
            long activeJobs,
            long totalApplications,
            long inProgress,
            List<RecentApplication> recentApplications
    ) {}

    @GetMapping
    public DashboardView overview(Principal principal) {

        Long userId = Long.parseLong(principal.getName());

        var recruiter = recruiters.findByUserId(userId)
                .orElseThrow(() ->
                    new ResponseStatusException(
                        HttpStatus.NOT_FOUND,
                        "Recruiter profile not found"
                    )
                );

        Long recruiterId = recruiter.getId();

       long activeJobs = jobs.countByRecruiter_Id(recruiterId);

        

long totalApplications =
        applications.countByJob_Recruiter_Id(recruiterId);

long inProgress =
        applications.countByJob_Recruiter_IdAndStatus(
            recruiterId, "SENT"
        );

List<RecentApplication> recent =
        applications
            .findTop5ByJob_Recruiter_IdOrderByAppliedAtDesc(recruiterId)
            .stream()
            .map(this::toRecentApplication)
            .toList();
           

        return new DashboardView(
            recruiter.getCompanyName(),
            activeJobs,
            totalApplications,
            inProgress,
            recent
        );
    }

    private RecentApplication toRecentApplication(Application application) {

        var applicant = application.getApplicant();

        return new RecentApplication(
            application.getId(),
            applicant.getFirstName(),
            applicant.getLastName(),
            application.getJob().getTitle(),
            application.getStatus(),
            application.getAppliedAt()
        );
    }
}

