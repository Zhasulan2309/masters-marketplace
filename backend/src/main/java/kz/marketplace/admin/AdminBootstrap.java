package kz.marketplace.admin;

import java.time.Instant;
import java.util.Locale;
import kz.marketplace.common.config.AdminBootstrapProperties;
import kz.marketplace.users.User;
import kz.marketplace.users.UserRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/**
 * Создаёт первого администратора при старте из ADMIN_EMAIL и ADMIN_PASSWORD.
 * Идемпотентно: при каждом запуске ничего не дублирует и пароль существующего аккаунта не меняет.
 */
@Component
public class AdminBootstrap {

    private static final Logger log = LoggerFactory.getLogger(AdminBootstrap.class);
    static final int MIN_PASSWORD_LENGTH = 12;

    private final AdminBootstrapProperties props;
    private final UserRepository users;
    private final PasswordEncoder encoder;

    public AdminBootstrap(AdminBootstrapProperties props, UserRepository users, PasswordEncoder encoder) {
        this.props = props;
        this.users = users;
        this.encoder = encoder;
    }

    @EventListener(ApplicationReadyEvent.class)
    @Transactional
    public void onReady() {
        boolean noEmail = props.email().isBlank();
        boolean noPassword = props.password().isBlank();
        if (noEmail && noPassword) return;                       // сидер выключен
        if (noEmail || noPassword) {
            throw new IllegalStateException("Для создания админа нужны оба значения: ADMIN_EMAIL и ADMIN_PASSWORD");
        }
        ensureAdmin(props.email(), props.password(), props.fullName());
    }

    @Transactional
    public void ensureAdmin(String rawEmail, String password, String fullName) {
        if (password.length() < MIN_PASSWORD_LENGTH) {
            // Падаем на старте: слабый пароль у админа хуже, чем отсутствие админа
            throw new IllegalStateException("ADMIN_PASSWORD должен быть не короче " + MIN_PASSWORD_LENGTH + " символов");
        }
        String email = rawEmail.trim().toLowerCase(Locale.ROOT);

        var existing = users.findByEmail(email);
        if (existing.isPresent()) {
            User u = existing.get();
            if (u.getRoles().add("ADMIN")) {
                log.warn("Существующему пользователю {} выдана роль ADMIN (ADMIN_EMAIL)", email);
            }
            if (u.getPasswordHash() == null) {
                log.warn("У {} нет пароля, вход в админку по email невозможен. Пароль не меняю автоматически", email);
            }
            return;
        }

        User admin = new User();
        admin.setEmail(email);
        admin.setPasswordHash(encoder.encode(password));
        admin.setFullName(fullName);
        admin.setEmailVerifiedAt(Instant.now());
        admin.getRoles().add(User.ROLE_CLIENT);
        admin.getRoles().add("ADMIN");
        users.save(admin);
        log.warn("Создан администратор {}. После первого входа смените пароль и уберите ADMIN_PASSWORD из окружения", email);
    }
}
