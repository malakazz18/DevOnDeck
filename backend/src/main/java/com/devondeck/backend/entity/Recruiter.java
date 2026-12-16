package com.devondeck.backend.entity;
import jakarta.persistence.*;
@Entity
@Table(name = "recruiter_profiles")
public class Recruiter 
{
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    private String companyName;
    private String website;
    private String domain;
    private String location;
    @Column(length = 2000)
    private String description;
    // Chaque recruteur est lié à un utilisateur
    @OneToOne
    @JoinColumn(name = "user_id", unique = true, nullable = false)
    private User user;
    public Recruiter() {}
    public Long getId() 
    {
        return id;
    }
    public void setId(Long id) 
    {
        this.id = id;
    }
    public String getCompanyName() 
    {
        return companyName;
    }
    public void setCompanyName(String companyName) 
    {
        this.companyName = companyName;
    }
    public String getWebsite() 
    {
        return website;
    }
    public void setWebsite(String website) 
    {
        this.website = website;
    }
        public String getDomain() 
    {
        return domain;
    }
    public void setDomain(String domain) 
    {
        this.domain = domain;
    }
    public String getLocation() 
    {
        return location;
    }
    public void setLocation(String location) 
    {
        this.location = location;
    }
    public String getDescription() 
    {
        return description;
    }
    public void setDescription(String description) 
    {
        this.description = description;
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
