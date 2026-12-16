
package com.devondeck.backend.dto;

public record JobRequest(
    String title,
    String description,
    String location,
    String workMode,
    String contractType,
    String requiredSkills,
    Long recruiterId
) {
}

