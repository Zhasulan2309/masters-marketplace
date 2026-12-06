package kz.marketplace.admin;

import jakarta.validation.Valid;
import java.util.UUID;
import kz.marketplace.common.PageResponse;
import kz.marketplace.common.error.ApiException;
import kz.marketplace.security.AuthPrincipal;
import kz.marketplace.specialists.SpecialistDtos.AdminProfileResponse;
import kz.marketplace.specialists.SpecialistDtos.ModerateInput;
import kz.marketplace.specialists.SpecialistDtos.ProfileResponse;
import kz.marketplace.specialists.SpecialistService;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** Доступ только для ADMIN задан в SecurityConfig (/api/v1/admin/**). */
@RestController
@RequestMapping("/api/v1/admin/specialists")
public class AdminSpecialistController {

    private final SpecialistService service;

    public AdminSpecialistController(SpecialistService service) {
        this.service = service;
    }

    @GetMapping
    public PageResponse<AdminProfileResponse> list(
            @RequestParam(required = false) String moderationStatus,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size) {
        if (moderationStatus != null
                && !moderationStatus.matches("DRAFT|PENDING|APPROVED|REJECTED")) {
            throw ApiException.badRequest("INVALID_STATUS_FILTER", "Неизвестный статус модерации");
        }
        return service.adminList(moderationStatus, Math.max(page, 0), size);
    }

    @PostMapping("/{id}/moderate")
    public ProfileResponse moderate(@AuthenticationPrincipal AuthPrincipal admin, @PathVariable UUID id,
                                    @Valid @RequestBody ModerateInput body) {
        return service.moderate(admin.userId(), id, body);
    }
}
