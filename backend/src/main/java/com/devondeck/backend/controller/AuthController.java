package com.devondeck.backend.controller;
import com.devondeck.backend.dto.SignupRequest;
import com.devondeck.backend.service.AuthService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import java.util.Map;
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
    public ResponseEntity<?> registerDeveloper(@RequestBody SignupRequest request) 
        {
            authService.registerDeveloper(request);
            return ResponseEntity.ok(Map.of("message", "Inscription développeur réussie") );
        }
    // Inscription recruteur
    @PostMapping("/register/recruiter")
    public ResponseEntity<?> registerRecruiter(@RequestBody SignupRequest request) 
    {
        authService.registerRecruiter(request);
        return ResponseEntity.ok(Map.of("message", "Inscription recruteur réussie"));
    }
}

