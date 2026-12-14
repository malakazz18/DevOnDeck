package com.devondeck.backend;

import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.AbstractMockHttpServletRequestBuilder;
import org.springframework.transaction.annotation.Transactional;
import tools.jackson.databind.ObjectMapper;
import static org.junit.jupiter.api.Assertions.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest
@AutoConfigureMockMvc
@Transactional
class ProfileFlowTests {
    @Autowired MockMvc mvc;
    @Autowired ObjectMapper json;
    private static final String ME = "/api/profiles/me";
    private static final String PROFILE = """
        {"biography":"API developer","featuredLanguages":["Python","Java"],"otherLanguages":["Go"],
         "frameworks":["Spring"],"libraries":["React"],"skills":"SQL",
         "workExperience":{"company":"Example","role":"Intern","duties":""}}
        """;

    private <T extends AbstractMockHttpServletRequestBuilder<T>> T csrf(T request, MockHttpSession session) throws Exception {
        var result = mvc.perform(get("/api/auth/csrf").session(session)).andExpect(status().isOk()).andReturn();
        String token = json.readTree(result.getResponse().getContentAsString()).get("token").asString();
        return request.session(session).header("X-CSRF-TOKEN", token);
    }

    private MockHttpSession registerAndLogin(String role) throws Exception {
        String email = UUID.randomUUID() + "@example.test";
        String credentials = "{\"email\":\"" + email + "\",\"password\":\"Test-pass1!\"";
        mvc.perform(post("/api/auth/register/" + role).contentType("application/json")
                .content(credentials + ",\"firstName\":\"Sam\",\"skills\":\"SQL\",\"companyName\":\"Example\"}"))
                .andExpect(status().isOk());
        var anonymous = new MockHttpSession();
        var result = mvc.perform(csrf(post("/api/auth/signin"), anonymous).contentType("application/json")
                .content(credentials + "}")).andExpect(status().isOk()).andReturn();
        var session = (MockHttpSession) result.getRequest().getSession(false);
        assertNotEquals(anonymous.getId(), session.getId());
        return session;
    }

    @Autowired jakarta.persistence.EntityManager entityManager;

    @Test
    void developerAndRecruiterExchangePrivateMessages() throws Exception {
        var developer = registerAndLogin("developer");
        var recruiter = registerAndLogin("recruiter");
        var outsider = registerAndLogin("developer");
        long devId = accountId(developer);
        long recId = accountId(recruiter);
        String toDev = "/api/messages/" + devId;
        String toRec = "/api/messages/" + recId;
        mvc.perform(get("/api/messages/contacts")).andExpect(status().isUnauthorized());
        mvc.perform(csrf(post(toRec), developer).contentType("application/json").content("{\"content\":\"Hello!\"}"))
                .andExpect(status().isCreated()).andExpect(jsonPath("$.senderId").value(devId));
        entityManager.flush();
        entityManager.clear();
        mvc.perform(get("/api/messages/contacts").session(recruiter))
                .andExpect(jsonPath("$[0].id").value(devId)).andExpect(jsonPath("$[0].preview").value("Hello!"));
        mvc.perform(get(toDev).session(recruiter)).andExpect(jsonPath("$[0].content").value("Hello!"));
        mvc.perform(csrf(post(toDev), recruiter).contentType("application/json").content("{\"content\":\"Hi there\"}"))
                .andExpect(status().isCreated());
        mvc.perform(get(toRec).session(developer)).andExpect(jsonPath("$[1].content").value("Hi there"));
        mvc.perform(get(toRec).session(outsider)).andExpect(jsonPath("$").isEmpty());
        mvc.perform(csrf(post(toDev), outsider).contentType("application/json").content("{\"content\":\"Hello\"}"))
                .andExpect(status().isNotFound());
        mvc.perform(csrf(post(toDev), recruiter).contentType("application/json").content("{\"content\":\"  \"}"))
                .andExpect(status().isBadRequest());
    }

    private long accountId(MockHttpSession session) throws Exception {
        var response = mvc.perform(get("/api/auth/me").session(session)).andReturn().getResponse();
        return json.readTree(response.getContentAsString()).get("id").asLong();
    }

    @Test
    void structuredCvAndPhotoSurviveReload() throws Exception {
        var session = registerAndLogin("developer");
        try (var stream = getClass().getResourceAsStream("/sample-developer-cv.pdf")) {
            var pdf = new org.springframework.mock.web.MockMultipartFile("file", "sample.pdf", "application/pdf", stream);
            mvc.perform(csrf(multipart(org.springframework.http.HttpMethod.PUT, "/api/workspace/cv/file").file(pdf), session))
                    .andExpect(status().isOk());
            mvc.perform(get("/api/workspace/cv/text").session(session))
                    .andExpect(status().isOk()).andExpect(content().string(org.hamcrest.Matchers.containsString("Skills: Python, SQL, React")));
        }
        String cv = """
            {"summary":"Engineer","entries":[{"category":"work","title":"Intern","organization":"Acme"},
             {"category":"study","title":"Computer science"}]}
            """;
        mvc.perform(csrf(put("/api/workspace/cv"), session).contentType("application/json").content(cv))
                .andExpect(status().isOk());
        var bytes = new java.io.ByteArrayOutputStream();
        javax.imageio.ImageIO.write(new java.awt.image.BufferedImage(8, 8, java.awt.image.BufferedImage.TYPE_INT_RGB), "jpeg", bytes);
        String photo = "data:image/jpeg;base64," + java.util.Base64.getEncoder().encodeToString(bytes.toByteArray());
        var input = json.readTree(PROFILE).deepCopy();
        ((tools.jackson.databind.node.ObjectNode) input).put("photo", photo);
        mvc.perform(csrf(put(ME), session).contentType("application/json").content(input.toString())).andExpect(status().isOk());
        entityManager.flush();
        entityManager.clear();
        mvc.perform(get("/api/workspace/cv").session(session)).andExpect(jsonPath("$.fields.entries[1].title").value("Computer science"));
        mvc.perform(get(ME).session(session)).andExpect(jsonPath("$.photo").value(photo));
    }

    @Test
    void sessionOwnershipDirectoryAndProfileLifecycle() throws Exception {
        mvc.perform(get(ME)).andExpect(status().isUnauthorized());
        var developer = registerAndLogin("developer");
        var other = registerAndLogin("developer");
        var recruiter = registerAndLogin("recruiter");
        mvc.perform(get("/api/workspace").session(developer))
                .andExpect(jsonPath("$.profileViews").value(0)).andExpect(jsonPath("$.entries").isEmpty());
        mvc.perform(get("/api/workspace/cv").session(recruiter)).andExpect(status().isForbidden());
        mvc.perform(csrf(put("/api/workspace/cv"), developer).contentType("application/json")
                .content("{\"summary\":\"Backend engineer\"}")).andExpect(status().isOk());
        mvc.perform(get("/api/workspace/cv").session(other)).andExpect(jsonPath("$.fields.summary").isEmpty());
        var pdf = new org.springframework.mock.web.MockMultipartFile("file", "resume.pdf",
                "application/pdf", "%PDF-1.7\n".getBytes(java.nio.charset.StandardCharsets.US_ASCII));
        mvc.perform(csrf(multipart(org.springframework.http.HttpMethod.PUT, "/api/workspace/cv/file").file(pdf), developer))
                .andExpect(status().isOk()).andExpect(jsonPath("$.fields.summary").value("Backend engineer"));
        mvc.perform(get("/api/workspace/cv/file").session(developer)).andExpect(content().bytes(pdf.getBytes()));
        mvc.perform(get("/api/workspace/cv/file").session(other)).andExpect(status().isNotFound());
        var original = mvc.perform(get(ME).session(developer)).andExpect(jsonPath("$.skills").value("SQL")).andReturn();
        long id = json.readTree(original.getResponse().getContentAsString()).get("id").asLong();

        mvc.perform(get("/api/profiles").session(developer)).andExpect(status().isOk());
        mvc.perform(get(ME).session(recruiter)).andExpect(status().isForbidden());
        mvc.perform(put(ME).session(developer).contentType("application/json").content(PROFILE)).andExpect(status().isForbidden());
        mvc.perform(csrf(put(ME), recruiter).contentType("application/json").content(PROFILE)).andExpect(status().isForbidden());
        mvc.perform(csrf(put(ME), developer).contentType("application/json")
                .content(PROFILE.replace("\"Python\",\"Java\"", "\"A\",\"B\",\"C\",\"D\",\"E\",\"F\"")))
                .andExpect(status().isBadRequest());
        mvc.perform(csrf(put(ME), developer).contentType("application/json")
                .content(PROFILE.replace("\"Example\"", "\"\""))).andExpect(status().isBadRequest());
        mvc.perform(csrf(put(ME), developer).contentType("application/json").content(PROFILE))
                .andExpect(status().isOk()).andExpect(jsonPath("$.workExperience.role").value("Intern"));
        mvc.perform(get(ME).session(other)).andExpect(jsonPath("$.biography").isEmpty());
        String row = "$[?(@.id == " + id + ")]";
        mvc.perform(get("/api/developers")).andExpect(status().isOk())
                .andExpect(jsonPath(row + ".email").isNotEmpty())
                .andExpect(jsonPath(row + ".workExperience").isEmpty());
        mvc.perform(get("/api/profiles")).andExpect(status().isUnauthorized());
        mvc.perform(get("/api/profiles").session(recruiter)).andExpect(status().isOk())
                .andExpect(jsonPath(row + ".workExperience.role").value(org.hamcrest.Matchers.hasItem("Intern")))
                .andExpect(jsonPath(row + ".email").isEmpty());
        mvc.perform(get("/api/profiles/" + id).session(recruiter)).andExpect(jsonPath("$.featuredLanguages[0]").value("Python"))
                .andExpect(jsonPath("$.password").doesNotExist()).andExpect(jsonPath("$.email").doesNotExist());
        mvc.perform(csrf(post(ME), developer).contentType("application/json").content(PROFILE)).andExpect(status().isConflict());
        mvc.perform(get("/api/profiles/" + id).session(recruiter)).andExpect(status().isOk());
        mvc.perform(get("/api/workspace").session(developer)).andExpect(jsonPath("$.profileViews").value(1));
        mvc.perform(csrf(delete(ME), developer)).andExpect(status().isNoContent());
        mvc.perform(get("/api/profiles/" + id).session(recruiter)).andExpect(status().isNotFound());
        mvc.perform(csrf(post(ME), developer).contentType("application/json").content(PROFILE)).andExpect(status().isCreated());
        mvc.perform(csrf(post("/api/auth/logout"), developer)).andExpect(status().isNoContent());
        assertTrue(developer.isInvalid());
    }
}
