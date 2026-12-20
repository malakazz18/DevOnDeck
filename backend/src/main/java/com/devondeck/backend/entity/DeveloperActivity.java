package com.devondeck.backend.entity;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "developer_activity", uniqueConstraints =
        @UniqueConstraint(columnNames = {"owner_id", "kind", "viewer_id"}))
public class DeveloperActivity {
    public enum Kind { PROFILE_VIEW, MATCHING_JOB, APPLICATION, INTERVIEW, MESSAGE, NOTIFICATION }

    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    @ManyToOne(optional = false) @JoinColumn(name = "owner_id")
    private User owner;
    @ManyToOne @JoinColumn(name = "viewer_id")
    private User viewer;
    @Enumerated(EnumType.STRING) @Column(nullable = false)
    private Kind kind;
    // Each existing PROFILE_VIEW row represents one visit before repeat visits were tracked.
    @Column(name = "view_count", nullable = false, columnDefinition = "bigint default 1")
    private long viewCount = 1;
    private String title;
    @Column(length = 2000)
    private String detail;
    private String link;
    @Column(name = "created_at")
    private LocalDateTime createdAt;
    public DeveloperActivity() {}
    public DeveloperActivity(User owner, Kind kind, String title, String detail) { this(owner, kind, title, detail, null); }
    public DeveloperActivity(User owner, Kind kind, String title, String detail, String link) {
        this.owner = owner; this.kind = kind; this.title = title; this.detail = detail; this.link = link;
    }
    @PrePersist void onCreate() { if (createdAt == null) createdAt = LocalDateTime.now(); }
    public String getLink() { return link; }
    public LocalDateTime getCreatedAt() { return createdAt; }
    public Kind getKind() { return kind; }
    public String getTitle() { return title; }
    public String getDetail() { return detail; }
    public Long getId() { return id; }
}
