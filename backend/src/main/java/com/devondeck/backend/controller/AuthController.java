package com.devondeck.backend.controller;
import com.devondeck.backend.dto.SignupRequest;
import com.devondeck.backend.service.AuthService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import java.util.Map;
import com.devondeck.backend.dto.SigninRequest;
import com.devondeck.backend.dto.SigninResponse;
import com.devondeck.backend.entity.User;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.web.context.HttpSessionSecurityContextRepository;
import org.springframework.security.web.csrf.CsrfToken;
import java.util.List;
import jakarta.validation.Valid;
import java.security.Principal;


@RestController
@RequestMapping("/api/auth")
public class AuthController 
{
    private final AuthService authService;
    public AuthController(AuthService authService) 
    {
        this.authService = authService;
    }

    // Inscription développeur
    @PostMapping("/register/developer")
    public ResponseEntity<?> registerDeveloper(@Valid @RequestBody SignupRequest request) {
        authService.registerDeveloper(request);
        return ResponseEntity.ok(Map.of("message", "Developer account created successfully."));
    }
    // Inscription recruteur
    @PostMapping("/register/recruiter")
    public ResponseEntity<?> registerRecruiter(@RequestBody SignupRequest request) 
    {
        authService.registerRecruiter(request);
        return ResponseEntity.ok(Map.of("message", "Recruiter account created successfully."));
    }


    // CONNEXION D'UN UTILISATEUR
    @PostMapping("/signin")
    public ResponseEntity<?> signin(@RequestBody SigninRequest request,
            HttpServletRequest http, HttpServletResponse httpResponse) {
        User user = authService.login(request.getEmail(), request.getPassword());
        var previous = http.getSession(false);
        if (previous != null) previous.invalidate();
        var authentication = UsernamePasswordAuthenticationToken.authenticated(
                user.getId().toString(), null, List.of(new SimpleGrantedAuthority("ROLE_" + user.getRole())));
        var context = SecurityContextHolder.createEmptyContext();
        context.setAuthentication(authentication);
        SecurityContextHolder.setContext(context);
        new HttpSessionSecurityContextRepository().saveContext(context, http, httpResponse);
        return ResponseEntity.ok(identity(user));
    }

    private SigninResponse identity(User user) {
        return new SigninResponse(user.getId(), user.getFirstName(), user.getLastName(), user.getEmail(), user.getRole());
    }

    @GetMapping("/me")
    public SigninResponse me(Principal principal) {
        return identity(authService.currentUser(Long.parseLong(principal.getName())));
    }

    @GetMapping("/csrf")
    public Map<String, String> csrf(CsrfToken token) {
        return Map.of("token", token.getToken());
    }
}

