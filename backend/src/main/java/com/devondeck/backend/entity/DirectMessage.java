package com.devondeck.backend.entity;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "direct_messages", indexes = @Index(columnList = "sender_id,recipient_id,id"))
public class DirectMessage {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    @ManyToOne(optional = false, fetch = FetchType.LAZY) @JoinColumn(name = "sender_id")
    private User sender;
    @ManyToOne(optional = false, fetch = FetchType.LAZY) @JoinColumn(name = "recipient_id")
    private User recipient;
    @Column(nullable = false, length = 2000)
    private String content;
    @Column(nullable = false)
    private Instant sentAt;

    protected DirectMessage() {}

    public DirectMessage(User sender, User recipient, String content) {
        this.sender = sender;
        this.recipient = recipient;
        this.content = content;
        this.sentAt = Instant.now();
    }
    public Long getId() { return id; }
    public Long getSenderId() { return sender.getId(); }
    public String getContent() { return content; }
    public Instant getSentAt() { return sentAt; }
}
