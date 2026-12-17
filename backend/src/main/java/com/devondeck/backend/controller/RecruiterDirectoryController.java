package com.devondeck.backend.controller;

import com.devondeck.backend.model.OfferStatus;
import com.devondeck.backend.repository.JobOfferRepository;
import com.devondeck.backend.repository.JobRepository;
import com.devondeck.backend.repository.RecruiterRepository;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

@RestController
@Transactional(readOnly = true)
public class RecruiterDirectoryController {
    private final RecruiterRepository recruiters;
    private final JobOfferRepository offers;
    private final JobRepository jobs;

    public RecruiterDirectoryController(RecruiterRepository recruiters, JobOfferRepository offers, JobRepository jobs) {
        this.recruiters = recruiters;
        this.offers = offers;
        this.jobs = jobs;
    }

    public record Company(Long id, String companyName, String domain, String location, String description) {}
    public record Opening(String id, String title, String description, String location, String contractType,
                          String workMode, LocalDateTime postedAt) {}
    public record CompanyProfile(Long id, String companyName, String domain, String location,
                                 String description, String website, List<Opening> jobs) {}

    @GetMapping("/api/recruiters")
    public List<Company> directory() {
        return recruiters.findAll().stream().map(r -> new Company(r.getId(), r.getCompanyName(),
                r.getDomain(), r.getLocation(), r.getDescription())).toList();
    }

    @GetMapping("/api/recruiters/{id}")
    public CompanyProfile profile(@PathVariable Long id) {
        var company = recruiters.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
        var openings = new ArrayList<Opening>();
        var today = LocalDate.now();
        // Offers use the account ID. Older jobs use the recruiter profile ID.
        for (var offer : offers.findByRecruiterIdOrderByCreatedAtDesc(company.getUser().getId())) {
            if (offer.getStatus() != OfferStatus.PUBLISHED ||
                    (offer.getDeadline() != null && offer.getDeadline().isBefore(today))) continue;
            openings.add(new Opening("offer-" + offer.getId(), offer.getTitle(), offer.getDescription(),
                    offer.getLocation(), offer.getContractType().name(), null, offer.getCreatedAt()));
        }
        for (var job : jobs.findByRecruiterId(id)) {
            openings.add(new Opening("job-" + job.getId(), job.getTitle(), job.getDescription(),
                    job.getLocation(), job.getContractType(), job.getWorkMode(), job.getPostedAt()));
        }
        openings.sort(Comparator.comparing(Opening::postedAt, Comparator.nullsLast(Comparator.reverseOrder())));
        return new CompanyProfile(id, company.getCompanyName(), company.getDomain(), company.getLocation(),
                company.getDescription(), company.getWebsite(), openings);
    }
}
