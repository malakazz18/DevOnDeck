package com.devondeck.backend.controller;

import com.devondeck.backend.entity.Reclamation;
import com.devondeck.backend.entity.User;
import com.devondeck.backend.repository.ReclamationRepository;
import com.devondeck.backend.repository.UserRepository;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.security.Principal;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/reclamations")
public class ReclamationController {

    private final ReclamationRepository reclamations;
    private final UserRepository users;

    public ReclamationController(ReclamationRepository reclamations, UserRepository users) {
        this.reclamations = reclamations;
        this.users = users;
    }

    public record ReclamationInput(@NotBlank @Size(max = 255) String subject,
                                   @NotBlank @Size(max = 3000) String message) {}

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public void create(@Valid @RequestBody ReclamationInput body, Principal principal) {
        User author = users.findById(Long.valueOf(principal.getName()))
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED));
        Reclamation r = new Reclamation();
        r.setAuthor(author);
        r.setSubject(body.subject());
        r.setMessage(body.message());
        reclamations.save(r);
    }
}