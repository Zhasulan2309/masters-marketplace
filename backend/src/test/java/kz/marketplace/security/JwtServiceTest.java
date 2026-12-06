package kz.marketplace.security;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.time.Duration;
import java.util.Set;
import java.util.UUID;
import kz.marketplace.common.config.JwtProperties;
import org.junit.jupiter.api.Test;

class JwtServiceTest {

    private static final String SECRET = "test-secret-test-secret-test-secret-1234";

    private JwtService service(String secret, Duration accessTtl) {
        return new JwtService(new JwtProperties(secret, accessTtl, Duration.ofDays(30)));
    }

    @Test
    void roundTripKeepsUserAndRoles() {
        JwtService jwt = service(SECRET, Duration.ofMinutes(15));
        UUID id = UUID.randomUUID();

        String token = jwt.issueAccessToken(id, Set.of("CLIENT", "SPECIALIST"));
        AuthPrincipal p = jwt.parse(token).orElseThrow();

        assertEquals(id, p.userId());
        assertEquals(Set.of("CLIENT", "SPECIALIST"), p.roles());
    }

    @Test
    void rejectsTokenSignedWithAnotherSecret() {
        String token = service(SECRET, Duration.ofMinutes(15))
                .issueAccessToken(UUID.randomUUID(), Set.of("CLIENT"));

        assertTrue(service("another-secret-another-secret-12345678", Duration.ofMinutes(15))
                .parse(token).isEmpty());
    }

    @Test
    void rejectsExpiredToken() {
        JwtService jwt = service(SECRET, Duration.ofSeconds(-5));
        String token = jwt.issueAccessToken(UUID.randomUUID(), Set.of("CLIENT"));

        assertTrue(jwt.parse(token).isEmpty());
    }

    @Test
    void rejectsGarbage() {
        assertTrue(service(SECRET, Duration.ofMinutes(15)).parse("not-a-jwt").isEmpty());
    }
}
