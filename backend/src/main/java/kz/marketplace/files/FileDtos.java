package kz.marketplace.files;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import java.time.Instant;
import java.util.Map;
import java.util.UUID;

public final class FileDtos {

    private FileDtos() {
    }

    public enum Purpose { AVATAR, ORDER_PHOTO, CHAT, PORTFOLIO, SPECIALIST_DOC, PRODUCT, CATEGORY }

    public record UploadUrlRequest(
            @NotBlank String contentType,
            @NotNull @Positive Long sizeBytes,
            @NotNull Purpose purpose) {
    }

    public record UploadUrlResponse(UUID fileId, String uploadUrl, Instant expiresAt) {
    }

    /** urls заполнены только у публичных файлов; для приватных используйте download-url. */
    public record FileRef(UUID id, Map<String, String> urls) {
    }

    public record DownloadUrlResponse(String url, Instant expiresAt) {
    }
}
