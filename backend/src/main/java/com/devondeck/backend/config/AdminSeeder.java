package com.devondeck.backend.config;

import com.devondeck.backend.entity.User;
import com.devondeck.backend.repository.UserRepository;
import org.springframework.boot.CommandLineRunner;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.crypto.password.PasswordEncoder;

@Configuration
public class AdminSeeder {

    @Bean
    CommandLineRunner seedAdmin(UserRepository users, PasswordEncoder encoder) {
        return args -> {
            String email = "admin@devondeck.com";
            if (users.findByEmail(email).isPresent()) return;
            User admin = new User();
            admin.setFirstName("Admin");
            admin.setLastName("DevOnDeck");
            admin.setEmail(email);
            admin.setPassword(encoder.encode("Admin1234!"));
            admin.setRole("ADMIN");
            users.save(admin);
        };
    }
}