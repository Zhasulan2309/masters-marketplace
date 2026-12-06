package kz.marketplace.common.config;

import java.time.Duration;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

@ConfigurationProperties(prefix = "app.auth")
public record AuthProperties(@DefaultValue Otp otp) {

    public record Otp(
            @DefaultValue("5m") Duration ttl,
            @DefaultValue("60s") Duration resendInterval,
            @DefaultValue("5") int hourlyLimit,
            @DefaultValue("5") int maxAttempts,
            @DefaultValue("") String fixedCode) {
    }
}
