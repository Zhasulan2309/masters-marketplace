package kz.marketplace.users;

import jakarta.validation.Valid;
import kz.marketplace.security.AuthPrincipal;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/me")
public class MeController {

    private final UserService users;

    public MeController(UserService users) {
        this.users = users;
    }

    @GetMapping
    public MeResponse me(@AuthenticationPrincipal AuthPrincipal principal) {
        return MeResponse.from(users.getActive(principal.userId()));
    }

    @PatchMapping
    public MeResponse update(@AuthenticationPrincipal AuthPrincipal principal,
                             @Valid @RequestBody UpdateMeRequest body) {
        return MeResponse.from(users.updateProfile(principal.userId(), body));
    }
}
