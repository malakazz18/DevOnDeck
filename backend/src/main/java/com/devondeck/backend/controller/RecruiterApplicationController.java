
package com.devondeck.backend.controller;

import com.devondeck.backend.entity.Application;
import com.devondeck.backend.entity.DeveloperCv;
import com.devondeck.backend.repository.ApplicationRepository;
import com.devondeck.backend.repository.RecruiterRepository;
import com.devondeck.backend.repository.DeveloperCvRepository;

import java.security.Principal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Set;
import java.nio.charset.StandardCharsets;

import org.springframework.http.HttpStatus;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ContentDisposition;
import org.springframework.http.ResponseEntity;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import com.devondeck.backend.entity.DeveloperActivity;
import com.devondeck.backend.repository.DeveloperActivityRepository;

@RestController
@RequestMapping("/api/recruiter/applications")
@Transactional(readOnly = true)
public class RecruiterApplicationController {

    private final ApplicationRepository applications;
    private final RecruiterRepository recruiters;
    private final DeveloperCvRepository cvs;
    private final DeveloperActivityRepository activities;

    public RecruiterApplicationController(ApplicationRepository applications, RecruiterRepository recruiters,
                                          DeveloperCvRepository cvs, DeveloperActivityRepository activities) {
        this.applications = applications;
        this.recruiters = recruiters;
        this.cvs = cvs;
        this.activities = activities;
    }

    // Les statuts autorisés
    private static final Set<String> ALLOWED_STATUSES =
            Set.of("SENT", "ACCEPTED", "REJECTED");

    // Informations affichées dans la liste
    public record ApplicationView(
            Long id,
            Long applicantId,
            String firstName,
            String lastName,
            String jobTitle,
            String status,
            LocalDateTime appliedAt
    ) {}

    // Informations du CV
    public record CvView(
            String summary,
            String experience,
            String education,
            String skills,
            List<DeveloperCv.CvEntry> entries,
            String filename,
            boolean hasDocument
    ) {}

    // Détails complets d'une candidature
    public record ApplicationDetails(
            ApplicationView application,
            String email,
            String phone,
            String coverLetter,
            CvView cv
    ) {}

    // Requête de modification du statut
    public record StatusRequest(String status) {}


    // 1. Identifier le recruteur connecté
    private Long getRecruiterId(Long userId) {

        return recruiters.findByUserId(userId)
                .orElseThrow(() ->
                        new ResponseStatusException(
                                HttpStatus.NOT_FOUND,
                                "Recruiter profile not found"
                        )
                ).getId();
    }


    // 2. Vérifier que la candidature appartient au recruteur
    private Application findApplication(
            Long id,
            Principal principal) {

        Long userId = Long.parseLong(principal.getName());
        Long recruiterId = getRecruiterId(userId);

        return applications.findByIdForRecruiter(
                        recruiterId, userId, id)
                .orElseThrow(() ->
                        new ResponseStatusException(
                                HttpStatus.NOT_FOUND,
                                "Application not found"
                        )
                );
    }


    // 3. Transformer une candidature pour l'affichage
    private ApplicationView toView(Application application) {

        var applicant = application.getApplicant();

        return new ApplicationView(
                application.getId(),
                applicant.getId(),
                applicant.getFirstName(),
                applicant.getLastName(),
                application.getJobTitle(),
                application.getStatus(),
                application.getAppliedAt()
        );
    }


    // 4. Consulter toutes les candidatures reçues
    @GetMapping
    public List<ApplicationView> getApplications(
            Principal principal) {

        Long userId = Long.parseLong(principal.getName());
        Long recruiterId = getRecruiterId(userId);

        return applications
                .findAllForRecruiter(recruiterId, userId)
                .stream()
                .map(this::toView)
                .toList();
    }


    // 5. Consulter les détails d'une candidature
    @GetMapping("/{id}")
    public ApplicationDetails getApplicationDetails(
            @PathVariable Long id,
            Principal principal) {

        Application application =
                findApplication(id, principal);

        var applicant = application.getApplicant();

        CvView cv = cvs.findById(applicant.getId())
                .map(c -> new CvView(
                        c.summary,
                        c.experience,
                        c.education,
                        c.skills,
                        List.copyOf(c.entries),
                        c.filename,
                        c.document != null
                                && c.document.length > 0
                ))
                .orElse(null);

        return new ApplicationDetails(
                toView(application),
                applicant.getEmail(),
                applicant.getPhone(),
                application.getCoverLetter(),
                cv
        );
    }


    // 6. Modifier le statut d'une candidature
    @PatchMapping("/{id}/status")
    @Transactional
    public ApplicationView updateStatus(
            @PathVariable Long id,
            @RequestBody StatusRequest request,
            Principal principal) {

        if (request.status() == null
                || !ALLOWED_STATUSES.contains(request.status())) {

            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "Invalid application status"
            );
        }

        Application application =
                findApplication(id, principal);

        if ("ACCEPTED".equals(application.getStatus())
                && !"ACCEPTED".equals(request.status())) {
            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "Accepted applications cannot change status"
            );
        }

        boolean newlyAccepted = "ACCEPTED".equals(request.status()) && !"ACCEPTED".equals(application.getStatus());
        application.setStatus(request.status());
        if (newlyAccepted)
            activities.save(new DeveloperActivity(application.getApplicant(), DeveloperActivity.Kind.NOTIFICATION,
                    "Application accepted", "Your application for " + application.getJobTitle() + " was accepted.","/developer-dashboard/applications"));

        return toView(applications.save(application));
    }


    // 7. Télécharger le CV du candidat
    @GetMapping("/{id}/cv")
    public ResponseEntity<byte[]> downloadCv(
            @PathVariable Long id,
            Principal principal) {

        Application application =
                findApplication(id, principal);

        DeveloperCv cv = cvs
                .findById(application.getApplicant().getId())
                .filter(c -> c.document != null
                        && c.document.length > 0)
                .orElseThrow(() ->
                        new ResponseStatusException(
                                HttpStatus.NOT_FOUND,
                                "CV document not found"
                        )
                );

        String filename = cv.filename == null
                || cv.filename.isBlank()
                ? "cv"
                : cv.filename;

        return ResponseEntity.ok()
                .contentType(MediaType.APPLICATION_OCTET_STREAM)
                .header(
                        HttpHeaders.CONTENT_DISPOSITION,
                        ContentDisposition.attachment()
                                .filename(filename,
                                        StandardCharsets.UTF_8)
                                .build()
                                .toString()
                )
                .header(HttpHeaders.CACHE_CONTROL, "no-store")
                .body(cv.document);
    }
}
