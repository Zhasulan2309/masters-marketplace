package kz.marketplace.auth;

import java.util.Locale;
import kz.marketplace.auth.AuthDtos.AuthResponse;
import kz.marketplace.auth.AuthDtos.LoginRequest;
import kz.marketplace.auth.AuthDtos.OtpVerifyRequest;
import kz.marketplace.auth.AuthDtos.RegisterRequest;
import kz.marketplace.auth.TokenService.TokenPair;
import kz.marketplace.common.error.ApiException;
import kz.marketplace.users.MeResponse;
import kz.marketplace.users.User;
import kz.marketplace.users.UserService;
import kz.marketplace.users.UserService.LoginResult;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

/**
 * Намеренно без @Transactional на уровне класса: каждый шаг (проверка кода, создание
 * пользователя, выдача токенов) идёт в своей транзакции, чтобы счётчик неверных попыток
 * сохранялся даже когда следом бросается исключение.
 */
@Service
public class AuthService {

    private final OtpService otp;
    private final UserService users;
    private final TokenService tokens;
    private final PasswordEncoder encoder;
    /** Хэш-заглушка: при неизвестном email всё равно считаем bcrypt, чтобы время ответа не выдавало существование аккаунта. */
    private final String dummyHash;

    public AuthService(OtpService otp, UserService users, TokenService tokens, PasswordEncoder encoder) {
        this.otp = otp;
        this.users = users;
        this.tokens = tokens;
        this.encoder = encoder;
        this.dummyHash = encoder.encode("not-a-real-password");
    }

    public void requestOtp(String rawPhone) {
        otp.request(PhoneNumbers.normalize(rawPhone));
    }

    public AuthResponse verifyOtp(OtpVerifyRequest req, String device) {
        String phone = PhoneNumbers.normalize(req.phone());
        switch (otp.verify(phone, req.code())) {
            case OK -> { }
            case TOO_MANY_ATTEMPTS -> throw ApiException.tooManyRequests("OTP_ATTEMPTS_EXCEEDED",
                    "Слишком много неверных попыток. Запросите новый код");
            case INVALID -> throw ApiException.badRequest("OTP_INVALID", "Неверный или просроченный код");
        }

        LoginResult result;
        try {
            result = users.loginByPhone(phone, req.fullName());
        } catch (DataIntegrityViolationException race) {
            // Два одновременных входа нового пользователя: второй находит уже созданную запись
            result = users.loginByPhone(phone, req.fullName());
        }
        return response(result.user(), tokens.issue(result.user(), device), result.isNew());
    }

    public AuthResponse register(RegisterRequest req, String device) {
        User user = users.registerByEmail(normalizeEmail(req.email()), encoder.encode(req.password()),
                req.fullName());
        return response(user, tokens.issue(user, device), true);
    }

    public AuthResponse login(LoginRequest req, String device) {
        User user = users.findByEmail(normalizeEmail(req.email()));
        String hash = user != null && user.getPasswordHash() != null ? user.getPasswordHash() : dummyHash;
        boolean ok = encoder.matches(req.password(), hash);
        if (user == null || user.getPasswordHash() == null || !ok) {
            throw ApiException.unauthorized("INVALID_CREDENTIALS", "Неверный email или пароль");
        }
        UserService.ensureActive(user);
        user = users.touchLogin(user.getId());
        return response(user, tokens.issue(user, device), false);
    }

    public AuthResponse refresh(String refreshToken, String device) {
        TokenService.Rotation r = tokens.rotate(refreshToken, device);
        return response(r.user(), r.tokens(), false);
    }

    public void logout(String refreshToken) {
        if (refreshToken != null && !refreshToken.isBlank()) tokens.revoke(refreshToken);
    }

    private static String normalizeEmail(String email) {
        return email.trim().toLowerCase(Locale.ROOT);
    }

    private static AuthResponse response(User user, TokenPair t, boolean isNew) {
        return new AuthResponse(t.accessToken(), t.refreshToken(), t.expiresIn(), isNew, MeResponse.from(user));
    }
}
