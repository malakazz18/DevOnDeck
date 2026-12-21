package com.devondeck.backend.dto;
import com.devondeck.backend.entity.WorkExperience;
import jakarta.validation.Valid;
// Cette classe reçoit les informations du formulaire React
public class SignupRequest 
{
    // Informations communes
    private String firstName;
    private String lastName;
    private String email;
    private String password;
    private String phone;
    // Informations développeur
    private String skills;
    private String education;
    private String experience;
    @Valid
    public WorkExperience workExperience;
    private String portfolio;
    // Informations recruteur
    private String companyName;
    private String website;
    private String description;
    // Constructeur vide
    public SignupRequest(){}
    // Getters et Setters
    public String getFirstName() 
    {
        return firstName;
    }
    public void setFirstName(String firstName)
    {
        this.firstName = firstName;
    }
    public String getLastName() 
    {
        return lastName;
    }
    public void setLastName(String lastName) 
    {
        this.lastName = lastName;
    }
    public String getEmail() 
    {
        return email;
    }
    public void setEmail(String email) 
    {
        this.email = email;
    }
    public String getPassword() 
    {
        return password;
    }
    public void setPassword(String password) 
    {
        this.password = password;
    }
    public String getPhone() 
    {
        return phone;
    }
    public void setPhone(String phone) 
    {
        this.phone = phone;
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
    public String getDescription() 
    {
        return description;
    }
    public void setDescription(String description) 
    {
        this.description = description;
    }
}
