package kz.marketplace.specialists;

import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotEmpty;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

public final class SpecialistDtos {

    private SpecialistDtos() {
    }

    public record ProfileInput(
            @NotNull Integer cityId,
            @NotEmpty @Size(max = 10) List<Integer> categoryIds,
            @Size(max = 2000) String bio,
            @Min(0) @Max(80) Integer experienceYears,
            @DecimalMin("0") BigDecimal hourlyRateFrom) {
    }

    public record DocumentInput(
            @NotNull @Pattern(regexp = "ID_CARD|CERTIFICATE|OTHER", message = "ID_CARD, CERTIFICATE или OTHER")
            String docType,
            @NotNull UUID fileId) {
    }

    public record AvailabilityInput(@NotNull Boolean isAvailable) {
    }

    public record ModerateInput(
            @NotNull @Pattern(regexp = "APPROVED|REJECTED", message = "APPROVED или REJECTED") String decision,
            @Size(max = 1000) String comment) {
    }

    public record DocumentDto(UUID id, String docType, UUID fileId) {
    }

    /** Профиль для самого мастера (схема SpecialistProfile в openapi.yaml). */
    public record ProfileResponse(
            UUID userId,
            String fullName,
            int cityId,
            List<Integer> categoryIds,
            String bio,
            Integer experienceYears,
            BigDecimal hourlyRateFrom,
            String moderationStatus,
            String moderationComment,
            @JsonProperty("isAvailable") boolean isAvailable,
            List<DocumentDto> documents) {
    }

    /** Профиль для админа: то же и контакты, названия города и категорий. */
    public record AdminProfileResponse(
            UUID userId,
            String fullName,
            String phone,
            String email,
            String cityName,
            List<String> categoryNames,
            String bio,
            Integer experienceYears,
            BigDecimal hourlyRateFrom,
            String moderationStatus,
            String moderationComment,
            List<DocumentDto> documents,
            Instant updatedAt) {
    }
}
