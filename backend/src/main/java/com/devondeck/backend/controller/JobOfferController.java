package com.devondeck.backend.controller;

import com.devondeck.backend.dto.JobOfferRequest;
import com.devondeck.backend.dto.JobOfferResponse;
import com.devondeck.backend.model.OfferStatus;
import com.devondeck.backend.service.JobOfferService;
import jakarta.validation.Valid;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/offers")
public class JobOfferController {

    private final JobOfferService service;

    public JobOfferController(JobOfferService service) {
        this.service = service;
    }


    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public JobOfferResponse create(@RequestHeader("X-Recruiter-Id") Long recruiterId,
                                   @Valid @RequestBody JobOfferRequest req) {
        return service.create(recruiterId, req);
    }

    @GetMapping("/mine")
    public List<JobOfferResponse> mine(@RequestHeader("X-Recruiter-Id") Long recruiterId) {
        return service.listMine(recruiterId);
    }

    @GetMapping
    public List<JobOfferResponse> published() {
        return service.listPublished();
    }

    @GetMapping("/{id}")
    public JobOfferResponse get(@PathVariable Long id) {
        return service.getById(id);
    }

    @PutMapping("/{id}")
    public JobOfferResponse update(@RequestHeader("X-Recruiter-Id") Long recruiterId,
                                   @PathVariable Long id,
                                   @Valid @RequestBody JobOfferRequest req) {
        return service.update(recruiterId, id, req);
    }

    @PatchMapping("/{id}/status")
    public JobOfferResponse status(@RequestHeader("X-Recruiter-Id") Long recruiterId,
                                   @PathVariable Long id,
                                   @RequestParam OfferStatus value) {
        return service.changeStatus(recruiterId, id, value);
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(@RequestHeader("X-Recruiter-Id") Long recruiterId, @PathVariable Long id) {
        service.delete(recruiterId, id);
    }
}
