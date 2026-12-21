package com.devondeck.backend.dto;

import com.devondeck.backend.model.ContractType;
import com.devondeck.backend.model.OfferStatus;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.LocalDate;
import java.util.List;

public record JobOfferRequest(
        @NotBlank @Size(max = 150) String title,
        @NotBlank @Size(max = 4000) String description,
        @NotBlank @Size(max = 150) String companyName,
        @Size(max = 150) String location,
        @NotNull ContractType contractType,
        @NotEmpty List<@NotBlank String> requiredSkills,
        LocalDate deadline,
        OfferStatus status
) {}
