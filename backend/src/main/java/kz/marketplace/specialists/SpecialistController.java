package kz.marketplace.specialists;

import jakarta.validation.Valid;
import kz.marketplace.security.AuthPrincipal;
import kz.marketplace.specialists.SpecialistDtos.AvailabilityInput;
import kz.marketplace.specialists.SpecialistDtos.DocumentDto;
import kz.marketplace.specialists.SpecialistDtos.DocumentInput;
import kz.marketplace.specialists.SpecialistDtos.ProfileInput;
import kz.marketplace.specialists.SpecialistDtos.ProfileResponse;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/specialists/me")
public class SpecialistController {

    private final SpecialistService service;

    public SpecialistController(SpecialistService service) {
        this.service = service;
    }

    @GetMapping
    public ProfileResponse get(@AuthenticationPrincipal AuthPrincipal p) {
        return service.get(p.userId());
    }

    /** Создаёт профиль (и выдаёт роль SPECIALIST) или обновляет существующий. */
    @PutMapping
    public ProfileResponse upsert(@AuthenticationPrincipal AuthPrincipal p, @Valid @RequestBody ProfileInput body) {
        return service.upsert(p.userId(), body);
    }

    @PostMapping("/documents")
    @ResponseStatus(HttpStatus.CREATED)
    public DocumentDto addDocument(@AuthenticationPrincipal AuthPrincipal p,
                                   @Valid @RequestBody DocumentInput body) {
        return service.addDocument(p.userId(), body);
    }

    @PostMapping("/submit")
    public ProfileResponse submit(@AuthenticationPrincipal AuthPrincipal p) {
        return service.submit(p.userId());
    }

    @PutMapping("/availability")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void availability(@AuthenticationPrincipal AuthPrincipal p, @Valid @RequestBody AvailabilityInput body) {
        service.setAvailability(p.userId(), body.isAvailable());
    }
}
