package com.devondeck.backend.controller;

import com.devondeck.backend.entity.DeveloperActivity;
import com.devondeck.backend.repository.DeveloperActivityRepository;
import java.security.Principal;
import java.util.List;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import java.time.LocalDateTime;
@RestController
@RequestMapping("/api/recruiter/notifications")
@Transactional(readOnly = true)
public class RecruiterNotificationController {
    private final DeveloperActivityRepository activities;
    public RecruiterNotificationController(DeveloperActivityRepository activities) { this.activities = activities; }

    public record Item(long id, String title, String detail, String link, LocalDateTime createdAt) {}

    @GetMapping
    public List<Item> list(Principal principal) {
        return activities.findByOwnerIdAndKindOrderByIdDesc(Long.parseLong(principal.getName()), DeveloperActivity.Kind.NOTIFICATION)
                .stream().map(a -> new Item(a.getId(), a.getTitle(), a.getDetail(), a.getLink(), a.getCreatedAt())).toList();
    }
}