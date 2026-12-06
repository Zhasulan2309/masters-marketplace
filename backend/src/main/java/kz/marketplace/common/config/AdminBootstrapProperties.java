package kz.marketplace.common.config;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

/** Первый администратор. Если email и password пустые, сидер выключен. Значений по умолчанию нет намеренно. */
@ConfigurationProperties(prefix = "app.bootstrap.admin")
public record AdminBootstrapProperties(
        @DefaultValue("") String email,
        @DefaultValue("") String password,
        @DefaultValue("Администратор") String fullName) {
}
