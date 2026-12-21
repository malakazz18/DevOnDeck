package com.devondeck.backend.controller;

import com.devondeck.backend.entity.Reclamation;
import com.devondeck.backend.model.OfferStatus;
import com.devondeck.backend.repository.ApplicationRepository;
import com.devondeck.backend.repository.JobOfferRepository;
import com.devondeck.backend.repository.ReclamationRepository;
import com.devondeck.backend.repository.UserRepository;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/dashboard")
@Transactional(readOnly = true)
public class AdminDashboardController {
    private final UserRepository users;
    private final JobOfferRepository offers;
    private final ApplicationRepository applications;
    private final ReclamationRepository reclamations;

    public AdminDashboardController(
            UserRepository users,
            JobOfferRepository offers,
            ApplicationRepository applications,
            ReclamationRepository reclamations) {
        this.users = users;
        this.offers = offers;
        this.applications = applications;
        this.reclamations = reclamations;
    }

    public record DashboardStats(
            long developerCount,
            long recruiterCount,
            long userCount,
            long offerCount,
            long publishedOfferCount,
            long applicationCount,
            long reclamationCount,
            long openReclamationCount,
            long resolvedReclamationCount) {}

    @GetMapping("/stats")
    public DashboardStats stats() {
        long waiting = reclamations.countByStatus(Reclamation.Status.EN_ATTENTE);
        long inProgress = reclamations.countByStatus(Reclamation.Status.EN_COURS);
        return new DashboardStats(
                users.countByRole("DEVELOPER"),
                users.countByRole("RECRUITER"),
                users.count(),
                offers.count(),
                offers.countByStatus(OfferStatus.PUBLISHED),
                applications.count(),
                reclamations.count(),
                waiting + inProgress,
                reclamations.countByStatus(Reclamation.Status.RESOLUE));
    }
}
