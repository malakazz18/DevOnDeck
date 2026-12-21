package com.devondeck.backend.controller;

import com.devondeck.backend.dto.ProfileDTO.*;
import com.devondeck.backend.service.ProfileService;
import jakarta.validation.Valid;
import java.security.Principal;
import java.util.List;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api")
public class ProfileController {
    private final ProfileService profiles;
    public ProfileController(ProfileService profiles) { this.profiles = profiles; }

    @GetMapping("/profiles/me")
    public ProfileView mine(Principal principal) { return profiles.mine(Long.parseLong(principal.getName())); }

    @PostMapping("/profiles/me") @ResponseStatus(HttpStatus.CREATED)
    public ProfileView create(Principal principal, @Valid @RequestBody ProfileInput input) {
        return profiles.create(Long.parseLong(principal.getName()), input);
    }

    @PutMapping("/profiles/me")
    public ProfileView update(Principal principal, @Valid @RequestBody ProfileInput input) {
        return profiles.update(Long.parseLong(principal.getName()), input);
    }

    @DeleteMapping("/profiles/me") @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(Principal principal) { profiles.delete(Long.parseLong(principal.getName())); }

    @GetMapping("/profiles")
    public List<ProfileView> directory() { return profiles.directory(ProfileView::from); }

    @GetMapping("/developers")
    @CrossOrigin(origins = "http://localhost:5173")
    public List<DeveloperResponse> publicDirectory() {
        return profiles.directory(DeveloperResponse::from);
    }

    @GetMapping("/profiles/{id}")
    public ProfileView one(@PathVariable long id, Principal principal) {
        return profiles.one(id, Long.parseLong(principal.getName()));
    }
}
