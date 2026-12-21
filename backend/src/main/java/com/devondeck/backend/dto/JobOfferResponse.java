package com.devondeck.backend.dto;

import com.devondeck.backend.model.ContractType;
import com.devondeck.backend.model.JobOffer;
import com.devondeck.backend.model.OfferStatus;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;

public record JobOfferResponse(
        Long id,
        String title,
        String description,
        String companyName,
        String location,
        ContractType contractType,
        List<String> requiredSkills,
        LocalDate deadline,
        OfferStatus status,
        Long recruiterId,
        LocalDateTime createdAt,
        LocalDateTime updatedAt
) {
    public static JobOfferResponse from(JobOffer o) {
        return new JobOfferResponse(o.getId(), o.getTitle(), o.getDescription(), o.getCompanyName(),
                o.getLocation(), o.getContractType(), List.copyOf(o.getRequiredSkills()), o.getDeadline(),
                o.getStatus(), o.getRecruiterId(), o.getCreatedAt(), o.getUpdatedAt());
    }
}
