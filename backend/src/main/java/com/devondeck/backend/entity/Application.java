package com.devondeck.backend.entity;

import com.devondeck.backend.model.JobOffer;
import jakarta.persistence.*;
import java.time.LocalDateTime;

// DEV-6 : candidature d'un développeur à une offre
@Entity
@Table(name = "applications", uniqueConstraints = {
        @UniqueConstraint(columnNames = {"job_id", "applicant_id"}),
        @UniqueConstraint(columnNames = {"offer_id", "applicant_id"})
}, check = @CheckConstraint(name = "applications_one_listing",
        constraint = "(job_id IS NULL) <> (offer_id IS NULL)"))
public class Application {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne
    @JoinColumn(name = "job_id")
    private Job job;

    @ManyToOne
    @JoinColumn(name = "offer_id")
    private JobOffer offer;

    @ManyToOne(optional = false)
    @JoinColumn(name = "applicant_id")
    private User applicant;

    @Column(length = 3000)
    private String coverLetter;

    private String status = "SENT";

    private LocalDateTime appliedAt;

    public Application() {}

    @PrePersist
    void onCreate() {
        if (appliedAt == null) appliedAt = LocalDateTime.now();
    }

    public Long getId() { return id; }
    public Job getJob() { return job; }
    public void setJob(Job job) { this.job = job; }
    public JobOffer getOffer() { return offer; }
    public void setOffer(JobOffer offer) { this.offer = offer; }
    public String getJobTitle() { return offer != null ? offer.getTitle() : job.getTitle(); }
    public User getApplicant() { return applicant; }
    public void setApplicant(User applicant) { this.applicant = applicant; }
    public String getCoverLetter() { return coverLetter; }
    public void setCoverLetter(String coverLetter) { this.coverLetter = coverLetter; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public LocalDateTime getAppliedAt() { return appliedAt; }
}
