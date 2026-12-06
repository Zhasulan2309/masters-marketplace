package kz.marketplace.auth;

import jakarta.annotation.PostConstruct;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.time.Duration;
import java.time.Instant;
import java.util.HexFormat;
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import kz.marketplace.common.config.AuthProperties;
import kz.marketplace.common.config.JwtProperties;
import kz.marketplace.common.error.ApiException;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class OtpService {

    public enum VerifyResult { OK, INVALID, TOO_MANY_ATTEMPTS }

    private static final Logger log = LoggerFactory.getLogger(OtpService.class);
    private static final SecureRandom RANDOM = new SecureRandom();

    private final OtpCodeRepository repo;
    private final SmsSender sms;
    private final AuthProperties.Otp cfg;
    private final byte[] hmacKey;

    public OtpService(OtpCodeRepository repo, SmsSender sms, AuthProperties props, JwtProperties jwt) {
        this.repo = repo;
        this.sms = sms;
        this.cfg = props.otp();
        this.hmacKey = jwt.secret().getBytes(StandardCharsets.UTF_8);
    }

    @PostConstruct
    void warnIfFixedCode() {
        if (!cfg.fixedCode().isBlank()) {
            log.warn("app.auth.otp.fixed-code задан: все SMS-коды одинаковы. Допустимо только в dev/тестах!");
        }
    }

    /** Создаёт и отправляет код. Сообщение SMS не содержит ничего, кроме кода и срока действия. */
    @Transactional
    public void request(String phone) {
        Instant now = Instant.now();

        repo.findFirstByPhoneOrderByCreatedAtDesc(phone).ifPresent(last -> {
            if (last.getCreatedAt().plus(cfg.resendInterval()).isAfter(now)) {
                throw ApiException.tooManyRequests("OTP_TOO_FREQUENT",
                        "Код уже отправлен. Повторите через минуту");
            }
        });
        if (repo.countByPhoneAndCreatedAtAfter(phone, now.minus(Duration.ofHours(1))) >= cfg.hourlyLimit()) {
            throw ApiException.tooManyRequests("OTP_LIMIT_EXCEEDED",
                    "Слишком много запросов кода. Попробуйте позже");
        }

        repo.invalidateAll(phone, now);   // действует только последний код
        String code = cfg.fixedCode().isBlank() ? randomCode() : cfg.fixedCode();
        repo.save(new OtpCode(phone, hash(phone, code), now.plus(cfg.ttl())));
        sms.send(phone, "Код входа: " + code + ". Действует " + cfg.ttl().toMinutes() + " мин.");
    }

    /**
     * Возвращает результат, а не бросает исключение: счётчик неверных попыток должен
     * сохраниться, а исключение откатило бы транзакцию.
     */
    @Transactional
    public VerifyResult verify(String phone, String code) {
        Instant now = Instant.now();
        var otp = repo.findFirstByPhoneAndConsumedAtIsNullAndExpiresAtAfterOrderByCreatedAtDesc(phone, now);
        if (otp.isEmpty()) return VerifyResult.INVALID;

        OtpCode c = otp.get();
        if (c.getAttempts() >= cfg.maxAttempts()) return VerifyResult.TOO_MANY_ATTEMPTS;

        boolean match = MessageDigest.isEqual(
                hash(phone, code == null ? "" : code).getBytes(StandardCharsets.UTF_8),
                c.getCodeHash().getBytes(StandardCharsets.UTF_8));
        if (!match) {
            repo.incrementAttempts(c.getId());
            return VerifyResult.INVALID;
        }
        return repo.consume(c.getId(), now) == 1 ? VerifyResult.OK : VerifyResult.INVALID;
    }

    private static String randomCode() {
        return String.format("%06d", RANDOM.nextInt(1_000_000));
    }

    /** HMAC с секретом сервера: утечка таблицы otp_codes не даёт перебрать 6 цифр офлайн. */
    private String hash(String phone, String code) {
        try {
            Mac mac = Mac.getInstance("HmacSHA256");
            mac.init(new SecretKeySpec(hmacKey, "HmacSHA256"));
            return HexFormat.of().formatHex(mac.doFinal((phone + ":" + code).getBytes(StandardCharsets.UTF_8)));
        } catch (GeneralSecurityException e) {
            throw new IllegalStateException(e);
        }
    }
}
