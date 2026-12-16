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

@RestController
@RequestMapping("/api/messages")
@Transactional(readOnly = true)
public class MessageController {
    private final DirectMessageRepository messages;
    private final UserRepository users;

    public MessageController(DirectMessageRepository messages, UserRepository users) {
        this.messages = messages;
        this.users = users;
    }

    private User current(Principal principal) {
        return users.findById(Long.parseLong(principal.getName())).orElseThrow(() -> new ResponseStatusException(UNAUTHORIZED));
    }
    private String opposite(User user) {
        return switch (user.getRole()) {
            case "DEVELOPER" -> "RECRUITER";
            case "RECRUITER" -> "DEVELOPER";
            default -> throw new ResponseStatusException(FORBIDDEN);
        };
    }
    private User peer(User me, long id) {
        String role = opposite(me);
        return users.findById(id).filter(u -> role.equals(u.getRole())).orElseThrow(() -> new ResponseStatusException(NOT_FOUND));
    }
    @GetMapping("/contacts")
    public List<DirectMessageRepository.Contact> contacts(Principal principal) {
        var me = current(principal);
        return messages.contacts(me.getId(), opposite(me));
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
        return messages.save(new DirectMessage(me, peer(me, id), body.content().strip()));
    }
}
