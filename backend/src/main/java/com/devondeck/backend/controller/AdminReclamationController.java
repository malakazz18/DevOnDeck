package com.devondeck.backend.controller;

import com.devondeck.backend.entity.Reclamation;
import com.devondeck.backend.entity.DirectMessage;
import com.devondeck.backend.entity.DeveloperActivity;
import com.devondeck.backend.repository.ReclamationRepository;
import com.devondeck.backend.repository.DirectMessageRepository;
import com.devondeck.backend.repository.DeveloperActivityRepository;
import com.devondeck.backend.repository.UserRepository;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.security.Principal;
import java.time.LocalDateTime;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

// L'administrateur consulte, suit et traite les réclamations
@RestController
@RequestMapping("/api/admin/reclamations")
@Transactional(readOnly = true)
public class AdminReclamationController {

    private final ReclamationRepository reclamations;
    private final UserRepository users;
    private final DirectMessageRepository messages;
    private final DeveloperActivityRepository activities;

    public AdminReclamationController(ReclamationRepository reclamations, UserRepository users,
                                      DirectMessageRepository messages,
                                      DeveloperActivityRepository activities) {
        this.reclamations = reclamations;
        this.users = users;
        this.messages = messages;
        this.activities = activities;
    }

    // Données renvoyées au frontend (détails complets d'une réclamation)
    public record ReclamationView(Long id, String subject, String message, String status,
                                  String adminReply, String authorName, String authorEmail, String authorRole,
                                  LocalDateTime createdAt, LocalDateTime updatedAt) {}

    // Donnée reçue pour changer le statut
    public record StatusUpdate(@NotNull Reclamation.Status status) {}
    public record ReplyUpdate(@NotBlank @Size(max = 3000) String reply) {}

    private ReclamationView view(Reclamation r) {
        var a = r.getAuthor();
        return new ReclamationView(r.getId(), r.getSubject(), r.getMessage(), r.getStatus().name(),
                r.getAdminReply(),
                a.getFirstName() + " " + a.getLastName(), a.getEmail(), a.getRole(),
                r.getCreatedAt(), r.getUpdatedAt());
    }

    // Lister toutes les réclamations (les plus récentes d'abord)
    @GetMapping
    public List<ReclamationView> list() {
        return reclamations.findAllByOrderByCreatedAtDesc().stream().map(this::view).toList();
    }

    // Consulter le détail d'une réclamation
    @GetMapping("/{id}")
    public ReclamationView details(@PathVariable Long id) {
        return view(reclamations.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND)));
    }

    // Mettre à jour le statut (EN_ATTENTE, EN_COURS, RESOLUE)
    @PutMapping("/{id}/status")
    @Transactional
    public ReclamationView updateStatus(@PathVariable Long id, @Valid @RequestBody StatusUpdate body) {
        Reclamation r = reclamations.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
        r.setStatus(body.status());
        return view(reclamations.save(r));
    }

    @PutMapping("/{id}/reply")
    @Transactional
    public ReclamationView updateReply(@PathVariable Long id, @Valid @RequestBody ReplyUpdate body,
                                       Principal principal) {
        Reclamation r = reclamations.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
        var admin = users.findById(Long.parseLong(principal.getName()))
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED));
        var author = r.getAuthor();
        var reply = body.reply().trim();

        r.setAdminReply(reply);
        messages.save(new DirectMessage(admin, author, reply));
        activities.save(new DeveloperActivity(author, DeveloperActivity.Kind.NOTIFICATION,
                "Complaint reply",
                "An administrator replied to your complaint: \"" + r.getSubject() + "\".",
                "DEVELOPER".equals(author.getRole()) ? "/developer-dashboard/messages"
                        : "/recruiter-dashboard/messages"));
        return view(reclamations.save(r));
    }
}