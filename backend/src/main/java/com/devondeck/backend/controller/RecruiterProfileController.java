package com.devondeck.backend.controller;

import com.devondeck.backend.entity.Recruiter;
import com.devondeck.backend.repository.RecruiterRepository;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.security.Principal;
import org.springframework.http.HttpStatus;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

// DEV-15 : le recruteur connecté gère SON profil (consulter + modifier)
@RestController
@RequestMapping("/api/recruiter/profile")
@Transactional(readOnly = true)
public class RecruiterProfileController {

    private final RecruiterRepository recruiters;

    public RecruiterProfileController(RecruiterRepository recruiters) {
        this.recruiters = recruiters;
    }

    // Données reçues pour modifier le profil (avec validation)
    public record ProfileUpdate(
            @NotBlank @Size(max = 100) String firstName,
            @NotBlank @Size(max = 100) String lastName,
            @Size(max = 30) String phone,
            @NotBlank @Size(max = 255) String companyName,
            @Size(max = 255) String domain,
            @Size(max = 255) String location,
            @Pattern(regexp = "^$|^https?://.+", message = "Website must start with http:// or https://")
            @Size(max = 255) String website,
            @Size(max = 2000) String description) {}

    // Données renvoyées au frontend (l'e-mail est en lecture seule)
    public record ProfileView(String firstName, String lastName, String email, String phone,
                              String companyName, String domain, String location,
                              String website, String description) {}

    // Le recruteur correspondant à l'utilisateur connecté
    private Recruiter current(Principal principal) {
        return recruiters.findByUserId(Long.parseLong(principal.getName()))
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
    }

    private ProfileView view(Recruiter r) {
        var u = r.getUser();
        return new ProfileView(u.getFirstName(), u.getLastName(), u.getEmail(), u.getPhone(),
                r.getCompanyName(), r.getDomain(), r.getLocation(),
                r.getWebsite(), r.getDescription());
    }

    // Consulter mon profil
    @GetMapping
    public ProfileView mine(Principal principal) {
        return view(current(principal));
    }

    // Modifier mon profil
    @PutMapping
    @Transactional
    public ProfileView update(@Valid @RequestBody ProfileUpdate body, Principal principal) {
        Recruiter recruiter = current(principal);
        var user = recruiter.getUser();
        user.setFirstName(body.firstName().trim());
        user.setLastName(body.lastName().trim());
        user.setPhone(body.phone());
        recruiter.setCompanyName(body.companyName().trim());
        recruiter.setDomain(body.domain());
        recruiter.setLocation(body.location());
        recruiter.setWebsite(body.website());
        recruiter.setDescription(body.description());
        return view(recruiters.save(recruiter));
    }
}
