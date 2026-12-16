package com.devondeck.backend.controller;

import com.devondeck.backend.repository.RecruiterRepository;
import java.util.List;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@Transactional(readOnly = true)
public class RecruiterDirectoryController {
    private final RecruiterRepository recruiters;

    public RecruiterDirectoryController(RecruiterRepository recruiters) {
        this.recruiters = recruiters;
    }

    public record Company(Long id, String companyName, String domain, String location, String description) {}

    @GetMapping("/api/recruiters")
    public List<Company> directory() {
        return recruiters.findAll().stream().map(r -> new Company(r.getId(), r.getCompanyName(),
                r.getDomain(), r.getLocation(), r.getDescription())).toList();
    }

}
