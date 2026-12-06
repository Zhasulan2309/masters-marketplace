package kz.marketplace.auth;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.Instant;
import java.util.Base64;
import java.util.HexFormat;
import kz.marketplace.common.config.JwtProperties;
import kz.marketplace.common.error.ApiException;
import kz.marketplace.security.JwtService;
import kz.marketplace.users.User;
import kz.marketplace.users.UserRepository;
import kz.marketplace.users.UserService;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Выдача пары токенов. Refresh-токен одноразовый (ротация): при обновлении старый отзывается.
 * Повторное предъявление уже использованного токена считается кражей, и все сессии пользователя закрываются.
 */
@Service
public class TokenService {

    public record TokenPair(String accessToken, String refreshToken, long expiresIn) {
    }

    public record Rotation(TokenPair tokens, User user) {
    }

    private static final SecureRandom RANDOM = new SecureRandom();

    private final RefreshTokenRepository refreshTokens;
    private final UserRepository users;
    private final JwtService jwt;
    private final JwtProperties props;

    public TokenService(RefreshTokenRepository refreshTokens, UserRepository users,
                        JwtService jwt, JwtProperties props) {
        this.refreshTokens = refreshTokens;
        this.users = users;
        this.jwt = jwt;
        this.props = props;
    }

    @Transactional
    public TokenPair issue(User user, String deviceInfo) {
        byte[] raw = new byte[32];
        RANDOM.nextBytes(raw);
        String refresh = Base64.getUrlEncoder().withoutPadding().encodeToString(raw);

        refreshTokens.save(new RefreshToken(user.getId(), sha256(refresh), deviceInfo,
                Instant.now().plus(props.refreshTtl())));
        String access = jwt.issueAccessToken(user.getId(), user.getRoles());
        return new TokenPair(access, refresh, jwt.accessTtlSeconds());
    }

    /** noRollbackFor: отзыв всех сессий при обнаружении повтора должен сохраниться, несмотря на исключение. */
    @Transactional(noRollbackFor = ApiException.class)
    public Rotation rotate(String refreshToken, String deviceInfo) {
        Instant now = Instant.now();
        RefreshToken stored = refreshTokens.findByTokenHash(sha256(refreshToken))
                .orElseThrow(() -> ApiException.unauthorized("INVALID_REFRESH_TOKEN", "Недействительный токен"));

        if (stored.getRevokedAt() != null) {
            refreshTokens.revokeAllForUser(stored.getUserId(), now);
            throw reused();
        }
        if (stored.getExpiresAt().isBefore(now)) {
            throw ApiException.unauthorized("REFRESH_TOKEN_EXPIRED", "Сессия истекла, войдите заново");
        }
        // Параллельный запрос с тем же токеном: выигрывает один, второй считается повтором
        if (refreshTokens.revoke(stored.getId(), now) == 0) {
            refreshTokens.revokeAllForUser(stored.getUserId(), now);
            throw reused();
        }

        User user = users.findById(stored.getUserId())
                .orElseThrow(() -> ApiException.unauthorized("UNAUTHORIZED", "Пользователь не найден"));
        UserService.ensureActive(user);
        user.setLastLoginAt(now);
        return new Rotation(issue(user, deviceInfo), user);
    }

    @Transactional
    public void revoke(String refreshToken) {
        refreshTokens.findByTokenHash(sha256(refreshToken))
                .ifPresent(t -> refreshTokens.revoke(t.getId(), Instant.now()));
    }

    private static ApiException reused() {
        return ApiException.unauthorized("REFRESH_TOKEN_REUSED", "Сессия завершена, войдите заново");
    }

    private static String sha256(String value) {
        try {
            byte[] d = MessageDigest.getInstance("SHA-256").digest(value.getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(d);
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException(e);
        }
    }
}
