package com.devondeck.backend.entity;
import jakarta.persistence.*;
import java.util.List;
import java.util.ArrayList;
import com.devondeck.backend.dto.ProfileDTO.ProfileInput;
@Entity
@Table(name = "developer_profiles")
public class Developer 
{
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    private String skills;
    @Column(columnDefinition="text") private String photo;
    public String getPhoto() { return photo; }
    private String education;
    private String experience;
    private String portfolio;
    @Column(length = 2000)
    private String biography;
    @Embedded
    private WorkExperience workExperience;
    @ElementCollection @OrderColumn(name = "position")
    private List<String> featuredLanguages = new ArrayList<>();
    @ElementCollection @OrderColumn(name = "position")
    private List<String> otherLanguages = new ArrayList<>();
    @ElementCollection @OrderColumn(name = "position")
    private List<String> frameworks = new ArrayList<>();
    @ElementCollection @OrderColumn(name = "position")
    private List<String> libraries = new ArrayList<>();

    public String getBiography() { return biography; }
    public WorkExperience getWorkExperience() { return workExperience; }
    public void setWorkExperience(WorkExperience value) { workExperience = value; }
    public List<String> getFeaturedLanguages() { return featuredLanguages; }
    public List<String> getOtherLanguages() { return otherLanguages; }
    public List<String> getFrameworks() { return frameworks; }
    public List<String> getLibraries() { return libraries; }

    public void apply(ProfileInput input) {
        if (input.photo() != null) photo = input.photo().isEmpty() ? null : input.photo();
        biography = input.biography();
        if (input.experience() != null) experience = input.experience();
        skills = input.skills();
        education = input.education();
        portfolio = input.portfolio();
        workExperience = input.workExperience();
        featuredLanguages.clear();
        input.featuredLanguages().stream().map(String::strip).forEach(featuredLanguages::add);
        otherLanguages.clear();
        input.otherLanguages().stream().map(String::strip).forEach(otherLanguages::add);
        frameworks.clear();
        input.frameworks().stream().map(String::strip).forEach(frameworks::add);
        libraries.clear();
        input.libraries().stream().map(String::strip).forEach(libraries::add);
    }
    // Chaque développeur est lié à un utilisateur
    @OneToOne
    @JoinColumn(name = "user_id", unique = true, nullable = false)
    private User user;
    public Developer() {}
    public Long getId() 
    {
        return id;
    }
    public void setId(Long id) 
    {
        this.id = id;
    }
    public String getSkills() 
    {
        return skills;
    }
    public void setSkills(String skills) 
    {
        this.skills = skills;
    }
    public String getEducation() 
    {
        return education;
    }
    public void setEducation(String education) 
    {
        this.education = education;
    }
    public String getExperience() 
    {
        return experience;
    }
    public void setExperience(String experience) 
    {
        this.experience = experience;
    }
    public String getPortfolio() 
    {
        return portfolio;
    }
    public void setPortfolio(String portfolio) 
    {
        this.portfolio = portfolio;
    }
    public User getUser() 
    {
        return user;
    }
    public void setUser(User user) 
    {
        this.user = user;
    }
}
