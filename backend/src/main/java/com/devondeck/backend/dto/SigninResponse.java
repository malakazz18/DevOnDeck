package com.devondeck.backend.dto;

// Classe qui représente la réponse après une connexion réussie
public class SigninResponse {

    private Long id;
    private String firstName;
    private String lastName;
    private String email;
    private String role;

    // Constructeur
    public SigninResponse(Long id, String firstName,
                          String lastName, String email, String role) {
        this.id = id;
        this.firstName = firstName;
        this.lastName = lastName;
        this.email = email;
        this.role = role;
    }

    // Getter de l'identifiant
    public Long getId() {
        return id;
    }

    // Getter du prénom
    public String getFirstName() {
        return firstName;
    }

    // Getter du nom
    public String getLastName() {
        return lastName;
    }

    // Getter de l'email
    public String getEmail() {
        return email;
    }

    // Getter du rôle
    public String getRole() {
        return role;
    }
}
