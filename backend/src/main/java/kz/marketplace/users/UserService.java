package kz.marketplace.users;

import java.time.Instant;
import java.util.Locale;
import java.util.UUID;
import kz.marketplace.common.error.ApiException;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class UserService {

    public record LoginResult(User user, boolean isNew) {
    }

    private final UserRepository users;

    public UserService(UserRepository users) {
        this.users = users;
    }

    /** Вход по SMS: находит пользователя по телефону или создаёт нового с ролью CLIENT. */
    @Transactional
    public LoginResult loginByPhone(String phone, String fullNameForNewUser) {
        Instant now = Instant.now();
        var existing = users.findByPhone(phone);
        if (existing.isPresent()) {
            User u = existing.get();
            ensureActive(u);
            if (u.getPhoneVerifiedAt() == null) u.setPhoneVerifiedAt(now);
            u.setLastLoginAt(now);
            return new LoginResult(u, false);
        }
        if (fullNameForNewUser == null || fullNameForNewUser.isBlank()) {
            throw ApiException.badRequest("FULL_NAME_REQUIRED", "Для регистрации укажите имя");
        }
        User u = new User();
        u.setPhone(phone);
        u.setFullName(fullNameForNewUser.trim());
        u.getRoles().add(User.ROLE_CLIENT);
        u.setPhoneVerifiedAt(now);
        u.setLastLoginAt(now);
        return new LoginResult(users.save(u), true);
    }

    @Transactional
    public User registerByEmail(String email, String passwordHash, String fullName) {
        if (users.existsByEmail(email)) {
            throw ApiException.conflict("EMAIL_TAKEN", "Пользователь с таким email уже есть");
        }
        User u = new User();
        u.setEmail(email);
        u.setPasswordHash(passwordHash);
        u.setFullName(fullName.trim());
        u.getRoles().add(User.ROLE_CLIENT);
        u.setLastLoginAt(Instant.now());
        return users.save(u);
    }

    @Transactional(readOnly = true)
    public User findByEmail(String email) {
        return users.findByEmail(email).orElse(null);
    }

    @Transactional
    public User touchLogin(UUID id) {
        User u = users.findById(id).orElseThrow(UserService::unauthorized);
        ensureActive(u);
        u.setLastLoginAt(Instant.now());
        return u;
    }

    @Transactional(readOnly = true)
    public User getActive(UUID id) {
        User u = users.findById(id).orElseThrow(UserService::unauthorized);
        ensureActive(u);
        return u;
    }

    @Transactional
    public User updateProfile(UUID id, UpdateMeRequest req) {
        User u = users.findById(id).orElseThrow(UserService::unauthorized);
        ensureActive(u);

        if (req.fullName() != null) u.setFullName(req.fullName().trim());
        if (req.locale() != null) u.setLocale(req.locale());
        if (req.email() != null) {
            String email = req.email().trim().toLowerCase(Locale.ROOT);
            if (!email.equals(u.getEmail())) {
                if (users.existsByEmail(email)) throw emailTaken();
                u.setEmail(email);
                u.setEmailVerifiedAt(null);   // новый адрес пока не подтверждён
            }
        }
        try {
            return users.saveAndFlush(u);
        } catch (DataIntegrityViolationException race) {
            throw emailTaken();               // параллельный запрос занял этот email первым
        }
    }

    private static ApiException emailTaken() {
        return ApiException.conflict("EMAIL_TAKEN", "Пользователь с таким email уже есть");
    }

    public static void ensureActive(User u) {
        if (!u.isActive()) {
            throw ApiException.forbidden("USER_BLOCKED", "Аккаунт заблокирован");
        }
    }

    private static ApiException unauthorized() {
        return ApiException.unauthorized("UNAUTHORIZED", "Пользователь не найден");
    }
}
