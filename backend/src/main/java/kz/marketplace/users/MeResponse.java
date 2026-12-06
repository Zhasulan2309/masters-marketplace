package kz.marketplace.users;

import java.util.List;
import java.util.UUID;

/** Схема Me из openapi.yaml (аватар и рейтинги добавим вместе с модулями files и reviews). */
public record MeResponse(
        UUID id,
        String phone,
        String email,
        String fullName,
        String locale,
        List<String> roles,
        String status) {

    public static MeResponse from(User u) {
        return new MeResponse(u.getId(), u.getPhone(), u.getEmail(), u.getFullName(), u.getLocale(),
                u.getRoles().stream().sorted().toList(), u.getStatus());
    }
}
