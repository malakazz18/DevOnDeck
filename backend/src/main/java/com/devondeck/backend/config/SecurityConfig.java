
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
public class SecurityConfig {

    @Bean
    public PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder();
    }

    @Bean
    public SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {
        http
                .cors(Customizer.withDefaults())
                .csrf(csrf -> csrf.ignoringRequestMatchers(
        "/api/auth/signin",
        "/api/auth/register/developer",
        "/api/auth/register/recruiter"
))
                .requestCache(AbstractHttpConfigurer::disable)
                .exceptionHandling(errors -> errors.authenticationEntryPoint(
                        (_, response, _) -> response.sendError(401)
                ))
                .logout(logout -> logout
                        .logoutUrl("/api/auth/logout")
                        .logoutSuccessHandler((_, response, _) -> response.setStatus(204))
                )
                .authorizeHttpRequests(auth -> auth
                        .dispatcherTypeMatchers(jakarta.servlet.DispatcherType.ERROR).permitAll()

                        // Public authentication routes
                        .requestMatchers(
                                "/api/auth/signin",
                                "/api/auth/csrf",
                                "/api/auth/register/**"
                        ).permitAll()

                                // Private recruiter offers - MUST be before public GET matchers
                                .requestMatchers(
                                        org.springframework.http.HttpMethod.GET,
                                        "/api/offers/mine",
                                        "/api/offers/mine/**"
                                ).hasRole("RECRUITER")

// Public GET routes
                                .requestMatchers(
                                        org.springframework.http.HttpMethod.GET,
                                        "/api/developers",
                                        "/api/jobs",
                                        "/api/recruiters",
                                        "/api/offers",
                                        "/api/offers/*"
                                ).permitAll()


                        .requestMatchers(
                                "/api/offers/mine",
                                "/api/offers/mine/**"
                        ).hasRole("RECRUITER")

                        .requestMatchers(
                                org.springframework.http.HttpMethod.PUT,
                                "/api/offers/*"
                        ).hasRole("RECRUITER")

                        .requestMatchers(
                                org.springframework.http.HttpMethod.PATCH,
                                "/api/offers/*/status"
                        ).hasRole("RECRUITER")

                        .requestMatchers(
                                org.springframework.http.HttpMethod.DELETE,
                                "/api/offers/*"
                        ).hasRole("RECRUITER")

                        // Private profile routes
                        .requestMatchers("/api/profiles/me").hasRole("DEVELOPER")
                        .requestMatchers(
                                org.springframework.http.HttpMethod.GET,
                                "/api/profiles",
                                "/api/profiles/*"
                        ).hasAnyRole("DEVELOPER", "RECRUITER")

                        .requestMatchers("/api/recruiter/profile", "/api/recruiter/notifications").hasRole("RECRUITER")

                       // Developer applications
                        .requestMatchers(
                        "/api/applications",
                        "/api/applications/**"
                        ).hasRole("DEVELOPER")

                        // Recruiter applications&
                        .requestMatchers(
                         "/api/recruiter/applications",
                        "/api/recruiter/applications/**"
                        ).hasRole("RECRUITER")

                        // Admin
                        .requestMatchers("/api/admin/**").hasRole("ADMIN")

                        // Developer workspace
                        .requestMatchers(
                                "/api/workspace",
                                "/api/workspace/**"
                        ).hasRole("DEVELOPER")

                        .requestMatchers("/api/reclamations")
                        .hasAnyRole("DEVELOPER", "RECRUITER")

                        .requestMatchers("/api/messages/**")
                        .hasAnyRole("DEVELOPER", "RECRUITER")

                        .anyRequest().authenticated()
                );

        return http.build();
    }

    @Bean
    public CorsConfigurationSource corsConfigurationSource() {
        CorsConfiguration configuration = new CorsConfiguration();

        configuration.setAllowedOriginPatterns(List.of(
                "http://localhost:*",
                "http://127.0.0.1:*",
                "https://devondeck-1.onrender.com"
        ));

        configuration.setAllowedMethods(List.of(
                "GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"
        ));

        configuration.setAllowCredentials(true);
        configuration.setAllowedHeaders(List.of("*"));

        UrlBasedCorsConfigurationSource source =
                new UrlBasedCorsConfigurationSource();

        source.registerCorsConfiguration("/**", configuration);

        return source;
    }
}
