package kz.marketplace.files;

import jakarta.validation.Valid;
import java.util.UUID;
import kz.marketplace.files.FileDtos.DownloadUrlResponse;
import kz.marketplace.files.FileDtos.FileRef;
import kz.marketplace.files.FileDtos.UploadUrlRequest;
import kz.marketplace.files.FileDtos.UploadUrlResponse;
import kz.marketplace.security.AuthPrincipal;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/files")
public class FileController {

    private final FileService files;

    public FileController(FileService files) {
        this.files = files;
    }

    @PostMapping("/upload-url")
    @ResponseStatus(HttpStatus.CREATED)
    public UploadUrlResponse uploadUrl(@AuthenticationPrincipal AuthPrincipal p,
                                       @Valid @RequestBody UploadUrlRequest body) {
        return files.createUpload(p.userId(), body);
    }

    @PostMapping("/{id}/confirm")
    public FileRef confirm(@AuthenticationPrincipal AuthPrincipal p, @PathVariable UUID id) {
        return files.confirm(p.userId(), id);
    }

    @GetMapping("/{id}/download-url")
    public DownloadUrlResponse downloadUrl(@AuthenticationPrincipal AuthPrincipal p, @PathVariable UUID id) {
        return files.downloadUrl(p.userId(), p.roles().contains("ADMIN"), id);
    }
}
