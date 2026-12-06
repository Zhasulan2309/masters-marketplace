package kz.marketplace.security;

import java.util.Set;
import java.util.UUID;

/** Данные из access-токена: кто пользователь и какие у него роли. */
public record AuthPrincipal(UUID userId, Set<String> roles) {
}
