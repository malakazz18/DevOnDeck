
package com.devondeck.backend.controller;

import com.devondeck.backend.dto.JobOfferRequest;
import com.devondeck.backend.dto.JobOfferResponse;
import com.devondeck.backend.model.OfferStatus;
import com.devondeck.backend.service.JobOfferService;
import jakarta.validation.Valid;
import java.security.Principal;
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

    private Long currentRecruiterId(Principal principal) {
        return Long.parseLong(principal.getName());
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public JobOfferResponse create(
            Principal principal,
            @Valid @RequestBody JobOfferRequest req) {
        return service.create(currentRecruiterId(principal), req);
    }

    @GetMapping("/mine")
    public List<JobOfferResponse> mine(Principal principal) {
        return service.listMine(currentRecruiterId(principal));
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
    public JobOfferResponse update(
            Principal principal,
            @PathVariable Long id,
            @Valid @RequestBody JobOfferRequest req) {
        return service.update(currentRecruiterId(principal), id, req);
    }

    @PatchMapping("/{id}/status")
    public JobOfferResponse status(
            Principal principal,
            @PathVariable Long id,
            @RequestParam OfferStatus value) {
        return service.changeStatus(currentRecruiterId(principal), id, value);
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(Principal principal, @PathVariable Long id) {
        service.delete(currentRecruiterId(principal), id);
    }
}
