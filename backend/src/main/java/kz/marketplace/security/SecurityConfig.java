package kz.marketplace.security;

import com.fasterxml.jackson.databind.ObjectMapper;
import kz.marketplace.common.error.ApiError;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;

@Configuration
public class SecurityConfig {

    @Bean
    SecurityFilterChain filterChain(HttpSecurity http, JwtService jwtService, ObjectMapper mapper)
            throws Exception {
        http
            .csrf(csrf -> csrf.disable())              // stateless API, токен в заголовке
            .cors(Customizer.withDefaults())
            .sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            .authorizeHttpRequests(auth -> auth
                .requestMatchers("/actuator/health", "/v3/api-docs/**", "/swagger-ui/**",
                        "/swagger-ui.html").permitAll()
                .requestMatchers("/api/v1/ping", "/api/v1/auth/**").permitAll()
                .requestMatchers(HttpMethod.GET, "/api/v1/specialists/me").authenticated()
                .requestMatchers(HttpMethod.GET, "/api/v1/specialists", "/api/v1/specialists/*").permitAll()
                .requestMatchers(HttpMethod.GET, "/api/v1/cities", "/api/v1/service-categories",
                        "/api/v1/product-categories", "/api/v1/products/**").permitAll()
                .requestMatchers("/api/v1/payments/webhook/**").permitAll()   // подпись проверяется внутри
                .requestMatchers("/api/v1/admin/**").hasRole("ADMIN")
                .requestMatchers("/api/v1/supplier/**").hasRole("SUPPLIER")
                .anyRequest().authenticated())
            .exceptionHandling(e -> e
                .authenticationEntryPoint((req, res, ex) -> writeError(mapper, res, 401,
                        ApiError.of("UNAUTHORIZED", "Требуется авторизация")))
                .accessDeniedHandler((req, res, ex) -> writeError(mapper, res, 403,
                        ApiError.of("FORBIDDEN", "Недостаточно прав"))))
            .addFilterBefore(new JwtAuthFilter(jwtService), UsernamePasswordAuthenticationFilter.class);
        return http.build();
    }

    @Bean
    PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder();
    }

    private static void writeError(ObjectMapper mapper, jakarta.servlet.http.HttpServletResponse res,
                                   int status, ApiError body) throws java.io.IOException {
        res.setStatus(status);
        res.setContentType(MediaType.APPLICATION_JSON_VALUE);
        res.setCharacterEncoding("UTF-8");
        mapper.writeValue(res.getWriter(), body);
    }
}
