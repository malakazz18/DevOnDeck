package com.devondeck.backend.dto;

import com.devondeck.backend.entity.Developer;
import com.devondeck.backend.entity.WorkExperience;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import java.util.List;
import java.util.stream.Stream;
import java.util.Locale;

public final class ProfileDTO {
    private ProfileDTO() {}

    public record ProfileInput(
        @Size(max = 2000) String biography,
        @NotNull @Size(max = 5) List<@NotBlank @Size(max = 80) String> featuredLanguages,
        @NotNull List<@NotBlank @Size(max = 80) String> otherLanguages,
        @NotNull List<@NotBlank @Size(max = 80) String> frameworks,
        @NotNull List<@NotBlank @Size(max = 80) String> libraries,
        @Size(max = 255) String skills, @Size(max = 255) String education,
        @Size(max = 255) String portfolio, @Size(max = 255) String experience, @Valid WorkExperience workExperience,
        @Size(max=100000) @Pattern(regexp="(?:data:image/jpeg;base64,/9j/[A-Za-z0-9+/]*={0,2})?") String photo
    ) {
        @AssertTrue(message = "Choose each language only once.")
        public boolean isLanguageSelectionUnique() {
            if (featuredLanguages == null || otherLanguages == null) return true;
            return Stream.concat(featuredLanguages.stream(), otherLanguages.stream())
                    .filter(java.util.Objects::nonNull).map(value -> value.strip().toLowerCase(Locale.ROOT))
                    .distinct().count() == featuredLanguages.size() + otherLanguages.size();
        }
    }

    public record ProfileView(Long id, Long userId, String firstName, String lastName, String biography,
            List<String> featuredLanguages, List<String> otherLanguages, List<String> frameworks,
            List<String> libraries, String skills, String education, String portfolio,
            String experience, WorkExperience workExperience, String photo) {
        public static ProfileView from(Developer profile) {
            var user = profile.getUser();
            return new ProfileView(profile.getId(), user.getId(), user.getFirstName(), user.getLastName(),
                    profile.getBiography(), List.copyOf(profile.getFeaturedLanguages()), List.copyOf(profile.getOtherLanguages()),
                    List.copyOf(profile.getFrameworks()), List.copyOf(profile.getLibraries()), profile.getSkills(),
                    profile.getEducation(), profile.getPortfolio(), profile.getExperience(), profile.getWorkExperience(), profile.getPhoto());
        }
    }

    public record DeveloperResponse(
        Long id,
        String firstName,
        String lastName,
        String email,
        String skills,
        String education,
        String experience,
        String portfolio,
        String biography,
        List<String> featuredLanguages,
        List<String> otherLanguages,
        List<String> frameworks,
        List<String> libraries, String photo
    ) {
        public static DeveloperResponse from(Developer developer) {
            return new DeveloperResponse(
                developer.getId(),
                developer.getUser().getFirstName(),
                developer.getUser().getLastName(),
                developer.getUser().getEmail(),
                developer.getSkills(),
                developer.getEducation(),
                developer.getExperience(),
                developer.getPortfolio(),
                developer.getBiography(),
                developer.getFeaturedLanguages(),
                developer.getOtherLanguages(),
                developer.getFrameworks(),
                developer.getLibraries(), developer.getPhoto()
            );
        }
    }
}
