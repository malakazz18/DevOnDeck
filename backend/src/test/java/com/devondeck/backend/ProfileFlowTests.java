package com.devondeck.backend;

import java.util.List;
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
    void organizationProfileOnlyShowsItsOwnOpenOffers() throws Exception {
        var developer = registerAndLogin("developer");
        var recruiter = registerAndLogin("recruiter");
        var other = registerAndLogin("recruiter");
        long company = entityManager.createQuery("select r.id from Recruiter r where r.user.id = :user", Long.class)
                .setParameter("user", accountId(recruiter)).getSingleResult();
        String path = "/api/recruiters/" + company;
        mvc.perform(get(path)).andExpect(status().isUnauthorized());
        mvc.perform(get("/api/recruiters/-1").session(developer)).andExpect(status().isNotFound());
        mvc.perform(get(path).session(developer)).andExpect(jsonPath("$.jobs").isEmpty());

        String offer = """
            {"title":"Backend engineer","companyName":"Example","contractType":"CDI",
             "description":"Build APIs","requiredSkills":["Java"],"status":"%s","deadline":"%s"}
            """;
        for (var owner : List.of(recruiter, other)) {
            mvc.perform(csrf(post("/api/offers"), owner).contentType("application/json")
                    .content(offer.formatted("PUBLISHED", "2099-12-31"))).andExpect(status().isCreated());
        }
        mvc.perform(csrf(post("/api/offers"), recruiter).contentType("application/json")
                .content(offer.formatted("DRAFT", "2099-12-31"))).andExpect(status().isCreated());
        mvc.perform(csrf(post("/api/offers"), recruiter).contentType("application/json")
                .content(offer.formatted("PUBLISHED", "2001-01-01"))).andExpect(status().isCreated());
        mvc.perform(get(path).session(developer)).andExpect(status().isOk())
                .andExpect(jsonPath("$.companyName").value("Example"))
                .andExpect(jsonPath("$.jobs.length()").value(1))
                .andExpect(jsonPath("$.jobs[0].title").value("Backend engineer"))
                .andExpect(jsonPath("$.user").doesNotExist()).andExpect(jsonPath("$.email").doesNotExist());
        mvc.perform(get("/api/recruiter/dashboard").session(recruiter))
                .andExpect(status().isOk()).andExpect(jsonPath("$.activeJobs").value(1));

        var legacyJob = new com.devondeck.backend.entity.Job();
        legacyJob.setTitle("Existing job");
        legacyJob.setRecruiter(entityManager.getReference(com.devondeck.backend.entity.Recruiter.class, company));
        entityManager.persist(legacyJob);
        var jobsResponse = mvc.perform(get("/api/jobs").session(developer))
                .andExpect(status().isOk()).andReturn();
        var jobResponses = json.readTree(jobsResponse.getResponse().getContentAsString());
        tools.jackson.databind.JsonNode legacyJobResponse = null;
        for (var jobResponse : jobResponses) {
            if ("Existing job".equals(jobResponse.path("title").asString())) {
                legacyJobResponse = jobResponse;
                break;
            }
        }
        assertNotNull(legacyJobResponse);
        assertEquals(accountId(recruiter), legacyJobResponse.path("recruiterUserId").asLong());
        mvc.perform(get("/api/recruiter/dashboard").session(recruiter))
                .andExpect(jsonPath("$.activeJobs").value(2));
        mvc.perform(get("/api/recruiter/dashboard").session(other))
                .andExpect(jsonPath("$.activeJobs").value(1));
    }

    @Test
    void developersApplyToPublishedOffersAndOnlyTheOwnerReceivesThem() throws Exception {
        var developer = registerAndLogin("developer");
        var recruiter = registerAndLogin("recruiter");
        var other = registerAndLogin("recruiter");
        var created = mvc.perform(csrf(post("/api/offers"), recruiter).contentType("application/json")
                .content("""
                    {"title":"Mobile engineer","companyName":"Example","contractType":"CDI",
                     "description":"Build apps","requiredSkills":["Dart"],"status":"PUBLISHED"}
                    """)).andExpect(status().isCreated()).andReturn();
        long id = json.readTree(created.getResponse().getContentAsString()).get("id").asLong();
        var body = "{\"offerId\":" + id + ",\"coverLetter\":\"I build apps.\"}";
        String path = "/api/applications";
        mvc.perform(csrf(post(path), developer).contentType("application/json").content(body))
                .andExpect(status().isBadRequest());
        mvc.perform(csrf(put("/api/workspace/cv"), developer).contentType("application/json")
                .content("{\"skills\":\"Dart\"}")).andExpect(status().isOk());
        mvc.perform(csrf(post(path), developer).contentType("application/json").content(body))
                .andExpect(status().isOk()).andExpect(jsonPath("$.offerId").value(id))
                .andExpect(jsonPath("$.jobTitle").value("Mobile engineer"));
        mvc.perform(csrf(post(path), developer).contentType("application/json").content(body))
                .andExpect(status().isConflict());
        mvc.perform(csrf(post(path), developer).contentType("application/json")
                .content("{\"jobId\":1,\"offerId\":" + id + "}")).andExpect(status().isBadRequest());
        mvc.perform(get(path + "/mine").session(developer)).andExpect(jsonPath("$.length()").value(1))
                .andExpect(jsonPath("$[0].companyName").value("Example"));
        mvc.perform(get("/api/recruiter/dashboard").session(recruiter))
                .andExpect(jsonPath("$.totalApplications").value(1))
                .andExpect(jsonPath("$.inProgress").value(1))
                .andExpect(jsonPath("$.recentApplications[0].jobTitle").value("Mobile engineer"));
        mvc.perform(get("/api/recruiter/dashboard").session(other))
                .andExpect(jsonPath("$.totalApplications").value(0));
        mvc.perform(csrf(patch("/api/offers/" + id + "/status?value=CLOSED"), recruiter))
                .andExpect(status().isOk());
        mvc.perform(csrf(post(path), developer).contentType("application/json").content(body))
                .andExpect(status().isNotFound());
    }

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
                .andExpect(status().isCreated());
        long outsiderId = accountId(outsider);
        mvc.perform(csrf(post("/api/messages/" + outsiderId), outsider)
                .contentType("application/json").content("{\"content\":\"Talking to myself\"}"))
                .andExpect(status().isNotFound());
        var contacts = mvc.perform(get("/api/messages/contacts").session(outsider))
                .andExpect(status().isOk()).andReturn();
        var contactIds = json.readTree(contacts.getResponse().getContentAsString());
        assertTrue(java.util.stream.StreamSupport.stream(contactIds.spliterator(), false)
                .anyMatch(contact -> contact.get("id").asLong() == devId));
        assertTrue(java.util.stream.StreamSupport.stream(contactIds.spliterator(), false)
                .anyMatch(contact -> contact.get("id").asLong() == recId));
        mvc.perform(csrf(post(toDev), recruiter).contentType("application/json").content("{\"content\":\"  \"}"))
                .andExpect(status().isBadRequest());
    }

    @Test
    void developerProfileExposesAccountIdForRecruiterMessaging() throws Exception {
        var recruiter = registerAndLogin("recruiter");
        var developer = registerAndLogin("developer");
        long developerUserId = accountId(developer);
        var profile = mvc.perform(get(ME).session(developer))
                .andExpect(status().isOk()).andReturn();
        long profileId = json.readTree(profile.getResponse().getContentAsString()).get("id").asLong();

        assertNotEquals(profileId, developerUserId);
        mvc.perform(get("/api/profiles/" + profileId).session(recruiter))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").value(profileId))
                .andExpect(jsonPath("$.userId").value(developerUserId));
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
        mvc.perform(get("/api/profiles/" + id).session(developer)).andExpect(status().isOk());
        mvc.perform(get("/api/workspace").session(developer)).andExpect(jsonPath("$.profileViews").value(0));
        mvc.perform(get("/api/profiles/" + id).session(recruiter)).andExpect(jsonPath("$.featuredLanguages[0]").value("Python"))
                .andExpect(jsonPath("$.password").doesNotExist()).andExpect(jsonPath("$.email").doesNotExist());
        mvc.perform(get("/api/workspace").session(developer)).andExpect(jsonPath("$.profileViews").value(1));
        mvc.perform(csrf(post(ME), developer).contentType("application/json").content(PROFILE)).andExpect(status().isConflict());
        mvc.perform(get("/api/profiles/" + id).session(recruiter)).andExpect(status().isOk());
        mvc.perform(get("/api/workspace").session(developer)).andExpect(jsonPath("$.profileViews").value(2));
        mvc.perform(get("/api/profiles/" + id).session(other)).andExpect(status().isOk());
        mvc.perform(get("/api/workspace").session(developer)).andExpect(jsonPath("$.profileViews").value(3))
                .andExpect(jsonPath("$.entries").isEmpty());
        mvc.perform(get("/api/workspace").session(other)).andExpect(jsonPath("$.profileViews").value(0));
        mvc.perform(csrf(delete(ME), developer)).andExpect(status().isNoContent());
        mvc.perform(get("/api/profiles/" + id).session(recruiter)).andExpect(status().isNotFound());
        mvc.perform(get("/api/workspace").session(developer)).andExpect(jsonPath("$.profileViews").value(3));
        mvc.perform(csrf(post(ME), developer).contentType("application/json").content(PROFILE)).andExpect(status().isCreated());
        mvc.perform(csrf(post("/api/auth/logout"), developer)).andExpect(status().isNoContent());
        assertTrue(developer.isInvalid());
    }
}
