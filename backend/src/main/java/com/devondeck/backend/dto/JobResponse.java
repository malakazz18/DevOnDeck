
package com.devondeck.backend.dto;

import java.time.LocalDateTime;

public record JobResponse(
    Long id,
    String title,
    String description,
    String location,
    String workMode,
    String contractType,
    String requiredSkills,
    LocalDateTime postedAt,
    String companyName,
    Long recruiterUserId
) {}
