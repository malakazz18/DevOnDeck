package com.devondeck.backend.controller;
import java.time.LocalDateTime;
import com.devondeck.backend.entity.DeveloperActivity.Kind;
import com.devondeck.backend.entity.DeveloperCv;
import com.devondeck.backend.entity.DeveloperCv.CvEntry;
import com.devondeck.backend.repository.*;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Size;
import java.io.IOException;
import java.io.Writer;
import org.apache.pdfbox.pdmodel.PDDocument;
import org.apache.pdfbox.text.PDFTextStripper;
import java.nio.charset.StandardCharsets;
import java.security.Principal;
import java.util.List;
import org.springframework.http.*;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/workspace")
@Transactional(readOnly = true)
public class DeveloperWorkspaceController {
    private final DeveloperCvRepository cvs;
    private final UserRepository users;
    private final DeveloperActivityRepository activities;

    public DeveloperWorkspaceController(DeveloperCvRepository cvs, UserRepository users, DeveloperActivityRepository activities) {
        this.cvs = cvs;
        this.users = users;
        this.activities = activities;
    }

    public record Activity(long id, Kind kind, String title, String detail, String link, LocalDateTime createdAt) {}
    public record Overview(long profileViews, List<Activity> entries) {}
    public record CvText(@Size(max=10000) String summary, @Size(max=10000) String experience,
                         @Size(max=10000) String education, @Size(max=10000) String skills,
                         @Size(max=100) List<@jakarta.validation.constraints.NotNull @Valid CvEntry> entries) {}
    public record CvView(CvText fields, String filename) {}

    @GetMapping
    public Overview overview(Principal principal) {
        long id = Long.parseLong(principal.getName());
        return new Overview(activities.sumViews(id, Kind.PROFILE_VIEW),
            activities.findByOwnerIdAndKindNotOrderByIdDesc(id, Kind.PROFILE_VIEW).stream()
                    .map(a -> new Activity(a.getId(), a.getKind(), a.getTitle(), a.getDetail(), a.getLink(), a.getCreatedAt())).toList());
    }

    private CvView view(DeveloperCv cv) {
        return new CvView(new CvText(cv.summary, cv.experience, cv.education, cv.skills, List.copyOf(cv.entries)), cv.filename);
    }

    @GetMapping("/cv")
    public CvView cv(Principal principal) {
        return cvs.findById(Long.parseLong(principal.getName())).map(this::view)
                .orElseGet(() -> new CvView(new CvText("", "", "", "", List.of()), null));
    }

    private DeveloperCv editable(Principal principal) {
        long id = Long.parseLong(principal.getName());
        var owner = users.findLockedById(id).orElseThrow();
        return cvs.findById(id).orElseGet(() -> new DeveloperCv(owner));
    }

    @PutMapping("/cv") @Transactional
    public CvView save(Principal principal, @Valid @RequestBody CvText fields) {
        var cv = editable(principal);
        cv.summary = fields.summary();
        cv.experience = fields.experience();
        cv.education = fields.education();
        cv.skills = fields.skills();
        if (fields.entries() != null) {
            cv.entries.clear();
            cv.entries.addAll(fields.entries());
        }
        return view(cvs.save(cv));
    }

    @PutMapping(value = "/cv/file", consumes = MediaType.MULTIPART_FORM_DATA_VALUE) @Transactional
    public CvView upload(Principal principal, @RequestParam("file") MultipartFile file) throws IOException {
        if (file.getSize() > 10 * 1024 * 1024) throw new ResponseStatusException(HttpStatus.CONTENT_TOO_LARGE);
        byte[] data = file.getBytes();
        if (!new String(data, 0, Math.min(data.length, 1024), StandardCharsets.ISO_8859_1).contains("%PDF-"))
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Choose a PDF file.");
        var cv = editable(principal);
        String name = file.getOriginalFilename();
        if (name == null || name.isBlank()) name = "resume.pdf";
        name = name.replace('\\', '/');
        name = name.substring(name.lastIndexOf('/') + 1).replaceAll("[\\p{Cntrl}]", "");
        cv.filename = name.isBlank() ? "resume.pdf" : name.substring(0, Math.min(name.length(), 255));
        cv.document = data;
        return view(cvs.save(cv));
    }

    @GetMapping("/cv/file")
    public ResponseEntity<byte[]> download(Principal principal) {
        var cv = savedDocument(principal);
        return ResponseEntity.ok().contentType(MediaType.APPLICATION_PDF).cacheControl(CacheControl.noStore())
                  .header(HttpHeaders.CONTENT_DISPOSITION, ContentDisposition.attachment()
                          .filename(cv.filename, StandardCharsets.UTF_8).build().toString()).body(cv.document);
    }

    private DeveloperCv savedDocument(Principal principal) {
        return cvs.findById(Long.parseLong(principal.getName())).filter(c -> c.document != null)
                  .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
    }

    @GetMapping(value = "/cv/text", produces = MediaType.TEXT_PLAIN_VALUE)
    public ResponseEntity<String> cvText(Principal principal) {
        byte[] document = savedDocument(principal).document;
        return ResponseEntity.ok().cacheControl(CacheControl.noStore())
                .body(extractPdfText(document));
    }

    private static String extractPdfText(byte[] document) {
        try (PDDocument pdf = PDDocument.load(document)) {
            if (!pdf.getCurrentAccessPermission().canExtractContent()) {
                throw new IOException("Text extraction is restricted.");
            }
            PDFTextStripper stripper = new PDFTextStripper();
            stripper.setSortByPosition(true);
            stripper.setEndPage(40);
            StringBuilder text = new StringBuilder();
            Writer destination = new Writer() {
                @Override public void write(char[] chars, int start, int length) throws IOException {
                    if (length > 80000 - text.length()) throw new IOException("CV text exceeds the import limit.");
                    text.append(chars, start, length);
                }
                @Override public void flush() {}
                @Override public void close() {}
            };
            stripper.writeText(pdf, destination);
            return text.toString();
        } catch (IOException e) {
            throw new ResponseStatusException(HttpStatus.UNPROCESSABLE_CONTENT, "Cannot extract text from this PDF.", e);
        }
    }
}
