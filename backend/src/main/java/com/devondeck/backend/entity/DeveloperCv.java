package com.devondeck.backend.entity;

import jakarta.persistence.*;
import jakarta.validation.constraints.*;

@Entity
public class DeveloperCv {
    @Embeddable
    public record CvEntry(
        @NotNull @Pattern(regexp = "work|study|project|certificate") String category,
        @NotBlank @Size(max=180) String title,
        @Size(max=180) String organization,
        @Size(max=120) String location,
        @Pattern(regexp="(?:[0-9]{4}-(?:0[1-9]|1[0-2]))?") String startMonth,
        @Pattern(regexp="(?:[0-9]{4}-(?:0[1-9]|1[0-2]))?") String endMonth,
        @Column(length=3000) @Size(max=3000) String description
    ) {}

    @Id private Long id;
    @MapsId @OneToOne(optional = false) @JoinColumn(name = "user_id")
    private User owner;
    @Column(length = 10000) public String summary;
    @Column(length = 10000) public String experience;
    @Column(length = 10000) public String education;
    @Column(length = 10000) public String skills;
    @ElementCollection @OrderColumn(name = "entry_position")
    public java.util.List<CvEntry> entries = new java.util.ArrayList<>();
    public String filename;
    @Column(columnDefinition = "bytea") public byte[] document;

    protected DeveloperCv() {}
    public DeveloperCv(User owner) { this.owner = owner; }
}
