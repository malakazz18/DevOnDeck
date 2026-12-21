package com.devondeck.backend.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Embeddable;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

@Embeddable
public class WorkExperience {
    @NotBlank @Size(max = 150)
    public String company;
    @NotBlank @Size(max = 150)
    public String role;
    @Size(max = 2000) @Column(length = 2000)
    public String duties;
}
