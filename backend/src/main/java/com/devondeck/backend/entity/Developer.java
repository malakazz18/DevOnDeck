package com.devondeck.backend.entity;
import jakarta.persistence.*;
@Entity
@Table(name = "developer_profiles")
public class Developer 
{
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    private String skills;
    private String education;
    private String experience;
    private String portfolio;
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
