package com.devondeck.backend.controller;

import com.devondeck.backend.entity.Application;
import com.devondeck.backend.model.OfferStatus;
import com.devondeck.backend.repository.*;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Size;
import java.security.Principal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;
import java.util.stream.Stream;
import org.springframework.http.HttpStatus;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import com.devondeck.backend.entity.DeveloperActivity;
import com.devondeck.backend.entity.User;

// DEV-6 : le développeur connecté postule aux offres et consulte ses candidatures
@RestController
@RequestMapping("/api/applications")
@Transactional(readOnly = true)
public class ApplicationController {

    private final ApplicationRepository applications;
    private final JobRepository jobs;
    private final JobOfferRepository offers;
    private final UserRepository users;
    private final DeveloperCvRepository cvs;
    private final DeveloperActivityRepository activities;

    public ApplicationController(ApplicationRepository applications, JobRepository jobs,
                                 JobOfferRepository offers, UserRepository users, DeveloperCvRepository cvs,DeveloperActivityRepository activities) {
        this.applications = applications;
        this.jobs = jobs;
        this.offers = offers;
        this.users = users;
        this.cvs = cvs;
        this.activities=activities;
    }

    public record ApplyRequest(Long jobId, Long offerId, @Size(max = 3000) String coverLetter) {}

    public record ApplicationView(Long id, Long jobId, Long offerId, String jobTitle, String companyName,
                                  String status, LocalDateTime appliedAt) {}

    private ApplicationView view(Application a) {
        var job = a.getJob();
        var offer = a.getOffer();
        return new ApplicationView(a.getId(), job == null ? null : job.getId(),
                offer == null ? null : offer.getId(), a.getJobTitle(),
                offer == null ? job.getRecruiter().getCompanyName() : offer.getCompanyName(),
                a.getStatus(), a.getAppliedAt());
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

        if ((body.jobId() == null) == (body.offerId() == null)) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Choose one listing.");
        }
        var applicant = users.findLockedById(userId).orElseThrow();
        var application = new Application();
        boolean alreadyApplied;
        if (body.offerId() != null) {
            var offer = offers.findById(body.offerId())
                    .filter(o -> o.getStatus() == OfferStatus.PUBLISHED)
                    .filter(o -> o.getDeadline() == null || !o.getDeadline().isBefore(LocalDate.now()))
                    .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Offer unavailable."));
            application.setOffer(offer);
            alreadyApplied = applications.existsByOfferIdAndApplicantId(offer.getId(), userId);
        } else {
            var job = jobs.findById(body.jobId())
                    .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Job not found."));
            application.setJob(job);
            alreadyApplied = applications.existsByJobIdAndApplicantId(job.getId(), userId);
        }
        if (alreadyApplied) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "You already applied to this job.");
        }

        // Il faut un CV enregistré (PDF ou texte) avant de postuler
        boolean hasCv = cvs.findById(userId)
                .map(cv -> cv.document != null || !cv.entries.isEmpty()
                        || Stream.of(cv.summary, cv.experience, cv.education, cv.skills)
                                .anyMatch(value -> value != null && !value.isBlank()))
                .orElse(false);
        if (!hasCv) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                    "Add your CV in \"My CV\" before applying.");
        }

        application.setApplicant(applicant);
        application.setCoverLetter(body.coverLetter());
        var saved = applications.save(application);
        User owner = application.getOffer() != null
                ? users.findById(application.getOffer().getRecruiterId()).orElse(null)
                : application.getJob().getRecruiter().getUser();
        if (owner != null)
            activities.save(new DeveloperActivity(owner, DeveloperActivity.Kind.NOTIFICATION, "New application",
                    applicant.getFirstName() + " " + applicant.getLastName() + " applied to " + application.getJobTitle() + ".",
                    "/recruiter-dashboard/applications"));
        return view(saved);
    }
}
