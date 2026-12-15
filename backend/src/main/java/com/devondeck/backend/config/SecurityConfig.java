package com.devondeck.backend.config;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;
import java.util.List;
@Configuration
public class SecurityConfig
{
        @Bean
        public PasswordEncoder passwordEncoder()
        {
                return new BCryptPasswordEncoder();
        }
        @Bean
        public SecurityFilterChain securityFilterChain(HttpSecurity http)
        {
                http
                .cors(Customizer.withDefaults())
                .csrf(csrf -> csrf.ignoringRequestMatchers("/api/auth/register/developer", "/api/auth/register/recruiter"))
                .requestCache(AbstractHttpConfigurer::disable)
                .exceptionHandling(errors -> errors.authenticationEntryPoint(
                        (_, response, _) -> response.sendError(401)))
                .logout(logout -> logout.logoutUrl("/api/auth/logout")
                        .logoutSuccessHandler((_, response, _) -> response.setStatus(204)))

.authorizeHttpRequests(auth -> auth
    .dispatcherTypeMatchers(jakarta.servlet.DispatcherType.ERROR).permitAll()
    // Authentification et inscription publiques
    .requestMatchers(
        "/api/auth/signin",
        "/api/auth/csrf",
        "/api/auth/register/**"
    ).permitAll()

    // Consultation publique des profils développeurs
    .requestMatchers(
        org.springframework.http.HttpMethod.GET,
        "/api/developers", "/api/jobs", "/api/recruiters"
    ).permitAll()

    // Routes privées des profils
    .requestMatchers("/api/profiles/me").hasRole("DEVELOPER")
    .requestMatchers(
        org.springframework.http.HttpMethod.GET,
        "/api/profiles",
        "/api/profiles/*"
    ).hasAnyRole("DEVELOPER", "RECRUITER")
     .requestMatchers("/api/recruiter/profile").hasRole("RECRUITER")
    // DEV-6 : candidatures du développeur
    .requestMatchers("/api/applications", "/api/applications/**").hasRole("DEVELOPER")
    // Espace administrateur : gestion des réclamations
    .requestMatchers("/api/admin/**").hasRole("ADMIN")
    // Espace développeur privé
    .requestMatchers(
        "/api/workspace",
        "/api/workspace/**"
    ).hasRole("DEVELOPER")
.requestMatchers("/api/reclamations").hasAnyRole("DEVELOPER", "RECRUITER")    // Toutes les autres routes restent protégées
    .requestMatchers("/api/messages/**").hasAnyRole("DEVELOPER","RECRUITER")
    .anyRequest().authenticated()
);

                return http.build();
        }
        @Bean
        public CorsConfigurationSource corsConfigurationSource()
        {
                CorsConfiguration configuration = new CorsConfiguration();
                configuration.setAllowedOrigins(List.of(
                "http://localhost:5173",
                "http://localhost:5174",
                "http://localhost:3000"));
                configuration.setAllowedMethods(List.of(
                "GET", "POST", "PUT", "DELETE", "OPTIONS"));
                configuration.setAllowCredentials(true);
                configuration.setAllowedHeaders(List.of("*"));
                UrlBasedCorsConfigurationSource source=new UrlBasedCorsConfigurationSource();
                source.registerCorsConfiguration("/**", configuration);
                return source;
        }
}

