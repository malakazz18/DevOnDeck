package com.devondeck.backend.service;
import com.devondeck.backend.dto.SignupRequest;
import com.devondeck.backend.entity.User;
import com.devondeck.backend.entity.Developer;
import com.devondeck.backend.entity.Recruiter;
import com.devondeck.backend.repository.UserRepository;
import com.devondeck.backend.repository.DeveloperRepository;
import com.devondeck.backend.repository.RecruiterRepository;
import org.springframework.stereotype.Service;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.HttpStatus;

@Service
public class AuthService 
{
    private final UserRepository userRepository;
    private final DeveloperRepository developerRepository;
    private final RecruiterRepository recruiterRepository;
    private final PasswordEncoder passwordEncoder;
    // Injection des repositories et du PasswordEncoder
    public AuthService(UserRepository userRepository,
                       DeveloperRepository developerRepository,
                       RecruiterRepository recruiterRepository,
                       PasswordEncoder passwordEncoder) 
        {
            this.userRepository = userRepository;
            this.developerRepository = developerRepository;
            this.recruiterRepository = recruiterRepository;
            this.passwordEncoder = passwordEncoder;
        }
    // INSCRIPTION DEVELOPER
    @Transactional
    public void registerDeveloper(SignupRequest request) 
    {
        // Vérifier si l'email existe déjà
        if (userRepository.existsByEmail(request.getEmail())) 
            {
                throw new ResponseStatusException(
                HttpStatus.CONFLICT,
                "This email address is already registered.");
            }
        // Créer l'utilisateur
        User user = new User();
        user.setFirstName(request.getFirstName());
        user.setLastName(request.getLastName());
        user.setEmail(request.getEmail());
        user.setPhone(request.getPhone());
        // Encoder le mot de passe
        user.setPassword(passwordEncoder.encode(request.getPassword()));
        user.setRole("DEVELOPER");
        // Enregistrer l'utilisateur
        user = userRepository.save(user);
        // Créer le profil développeur
        Developer developer = new Developer();
        developer.setSkills(request.getSkills());
        developer.setEducation(request.getEducation());
        developer.setExperience(request.getExperience());
        developer.setWorkExperience(request.workExperience);
        developer.setPortfolio(request.getPortfolio());
        // Relier le profil à l'utilisateur
        developer.setUser(user);
        // Enregistrer le profil
        developerRepository.save(developer);
    }
    // INSCRIPTION RECRUITER
    @Transactional
    public void registerRecruiter(SignupRequest request) 
    {
        // Vérifier si l'email existe déjà
        if (userRepository.existsByEmail(request.getEmail())) 
            {
                throw new ResponseStatusException(
                HttpStatus.CONFLICT,
                "This email address is already registered.");
            }
        // Créer l'utilisateur
        User user = new User();
        user.setEmail(request.getEmail());
        user.setPhone(request.getPhone());
        // Encoder le mot de passe
        user.setPassword(passwordEncoder.encode(request.getPassword()));
        user.setRole("RECRUITER");
        // Enregistrer l'utilisateur
        user = userRepository.save(user);
        // Créer le profil recruteur
        Recruiter recruiter = new Recruiter();
        recruiter.setCompanyName(request.getCompanyName());
        recruiter.setWebsite(request.getWebsite());
        recruiter.setDescription(request.getDescription());
        // Relier le profil à l'utilisateur
        recruiter.setUser(user);
        // Enregistrer le profil
        recruiterRepository.save(recruiter);
    }
   
// CONNEXION D'UN UTILISATEUR

public User currentUser(long id) {
    return userRepository.findById(id).orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED));
}

public User login(String email, String password) {

    // Rechercher l'utilisateur à partir de son email
    User user = userRepository.findByEmail(email)
        .orElseThrow(() -> new ResponseStatusException(
            HttpStatus.UNAUTHORIZED,
            "Incorrect email or password."
        ));

    // Vérifier si le mot de passe saisi correspond au mot de passe enregistré
    if (!passwordEncoder.matches(password, user.getPassword())) {

        // Si le mot de passe est incorrect, retourner une erreur 401
        throw new ResponseStatusException(
            HttpStatus.UNAUTHORIZED,
            "Incorrect email or password."
        );
    }

    // Si les identifiants sont corrects, retourner l'utilisateur
    return user;
}
}


