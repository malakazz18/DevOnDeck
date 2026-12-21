package com.devondeck.backend.dto;

// Classe qui récupère les informations du formulaire de connexion
public class SigninRequest {

    // Email de l'utilisateur
    private String email;

    // Mot de passe de l'utilisateur
    private String password;

    // Constructeur vide
    public SigninRequest() {
    }

    // Getter de l'email
    public String getEmail() {
        return email;
    }

    // Setter de l'email
    public void setEmail(String email) {
        this.email = email;
    }

    // Getter du mot de passe
    public String getPassword() {
        return password;
    }

    // Setter du mot de passe
    public void setPassword(String password) {
        this.password = password;
    }
}
