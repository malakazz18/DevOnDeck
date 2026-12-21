package com.devondeck.backend.controller;

import com.devondeck.backend.entity.*;
import com.devondeck.backend.repository.*;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import java.security.Principal;
import java.util.List;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import static org.springframework.http.HttpStatus.*;
import com.devondeck.backend.entity.DeveloperActivity;
import com.devondeck.backend.repository.DeveloperActivityRepository;

@RestController
@RequestMapping("/api/messages")
@Transactional(readOnly = true)
public class MessageController {
    private final DirectMessageRepository messages;
    private final UserRepository users;
    private final DeveloperActivityRepository activities;
    public MessageController(DirectMessageRepository messages, UserRepository users, DeveloperActivityRepository activities) {
        this.messages = messages;
        this.users = users;
        this.activities = activities;
    }
    private User current(Principal principal) {
        return users.findById(Long.parseLong(principal.getName())).orElseThrow(() -> new ResponseStatusException(UNAUTHORIZED));
    }
    private List<String> contactRoles(User user) {
        return switch (user.getRole()) {
            case "DEVELOPER" ->
                    List.of("DEVELOPER", "RECRUITER");
            case "RECRUITER" ->
                    List.of("DEVELOPER");
            default ->
                    throw new ResponseStatusException(FORBIDDEN);
        };
    }
    private User peer(User me, long id) {
        User peer = users.findById(id).orElseThrow(() -> new ResponseStatusException(NOT_FOUND));
        if (me.getId().equals(peer.getId()) || !contactRoles(me).contains(peer.getRole())) {
            throw new ResponseStatusException(NOT_FOUND);
        }
        return peer;
    }
    @GetMapping("/contacts")
    public List<DirectMessageRepository.Contact> contacts(Principal principal) {
        var me = current(principal);
        return messages.contacts(me.getId(), contactRoles(me));
    }
    @GetMapping("/{id}")
    public List<DirectMessage> conversation(Principal principal, @PathVariable long id) {
        var me = current(principal);
        return messages.conversation(me.getId(), peer(me, id).getId());
    }
    public record Compose(@NotBlank @Size(max=2000) String content) {}

    @PostMapping("/{id}") @ResponseStatus(CREATED) @Transactional
    public DirectMessage send(Principal principal, @PathVariable long id, @Valid @RequestBody Compose body) {
        var me = current(principal);
        var peer = peer(me, id);
        var saved = messages.save(new DirectMessage(me, peer, body.content().strip()));
        String base = "DEVELOPER".equals(peer.getRole()) ? "/developer-dashboard" : "/recruiter-dashboard";
        activities.save(new DeveloperActivity(peer, DeveloperActivity.Kind.NOTIFICATION, "New message",
                "DEVELOPER".equals(me.getRole()) ? me.getFirstName() + " " + me.getLastName() + " sent you a message."
                        : "A recruiter sent you a message.",
                base + "/messages"));
        return saved;
    }
}
