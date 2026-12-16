package com.devondeck.backend.service;

import com.devondeck.backend.dto.JobOfferRequest;
import com.devondeck.backend.dto.JobOfferResponse;
import com.devondeck.backend.exception.ForbiddenException;
import com.devondeck.backend.exception.NotFoundException;
import com.devondeck.backend.model.JobOffer;
import com.devondeck.backend.model.OfferStatus;
import com.devondeck.backend.repository.JobOfferRepository;
import java.util.ArrayList;
import java.util.List;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@Transactional
public class JobOfferService {

    private final JobOfferRepository repository;

    public JobOfferService(JobOfferRepository repository) {
        this.repository = repository;
    }

    // DEV-7 : publier une offre
    public JobOfferResponse create(Long recruiterId, JobOfferRequest req) {
        JobOffer offer = new JobOffer();
        offer.setRecruiterId(recruiterId);
        apply(offer, req);
        offer.setStatus(req.status() != null && req.status() != OfferStatus.CLOSED
                ? req.status() : OfferStatus.PUBLISHED);
        return JobOfferResponse.from(repository.save(offer));
    }

    // DEV-8 : gérer (modifier / changer le statut / supprimer / lister)
    public JobOfferResponse update(Long recruiterId, Long id, JobOfferRequest req) {
        JobOffer offer = findOwned(recruiterId, id);
        apply(offer, req);
        if (req.status() != null) offer.setStatus(req.status());
        return JobOfferResponse.from(offer);
    }

    public JobOfferResponse changeStatus(Long recruiterId, Long id, OfferStatus status) {
        JobOffer offer = findOwned(recruiterId, id);
        offer.setStatus(status);
        return JobOfferResponse.from(offer);
    }

    public void delete(Long recruiterId, Long id) {
        repository.delete(findOwned(recruiterId, id));
    }

    @Transactional(readOnly = true)
    public List<JobOfferResponse> listMine(Long recruiterId) {
        return repository.findByRecruiterIdOrderByCreatedAtDesc(recruiterId)
                .stream().map(JobOfferResponse::from).toList();
    }

    @Transactional(readOnly = true)
    public List<JobOfferResponse> listPublished() {
        return repository.findByStatusOrderByCreatedAtDesc(OfferStatus.PUBLISHED)
                .stream().map(JobOfferResponse::from).toList();
    }

    @Transactional(readOnly = true)
    public JobOfferResponse getById(Long id) {
        return JobOfferResponse.from(find(id));
    }

    private JobOffer find(Long id) {
        return repository.findById(id)
                .orElseThrow(() -> new NotFoundException("Offre introuvable : " + id));
    }

    private JobOffer findOwned(Long recruiterId, Long id) {
        JobOffer offer = find(id);
        if (!offer.getRecruiterId().equals(recruiterId)) {
            throw new ForbiddenException("Cette offre ne vous appartient pas");
        }
        return offer;
    }

    private void apply(JobOffer o, JobOfferRequest r) {
        o.setTitle(r.title().trim());
        o.setDescription(r.description().trim());
        o.setCompanyName(r.companyName().trim());
        o.setLocation(r.location());
        o.setContractType(r.contractType());
        o.setDeadline(r.deadline());
        o.setRequiredSkills(new ArrayList<>(r.requiredSkills().stream().map(String::trim).distinct().toList()));
    }
}
