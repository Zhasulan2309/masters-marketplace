package kz.marketplace.auth;

import static org.hamcrest.Matchers.hasItem;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import java.util.UUID;
import kz.marketplace.EmbeddedPostgresTestBase;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;

@SpringBootTest
@AutoConfigureMockMvc
@TestPropertySource(properties = {
        "app.auth.otp.fixed-code=123456",
        "app.auth.otp.resend-interval=0s"   // чтобы в тесте можно было сразу запросить второй код
})
class AuthFlowTest extends EmbeddedPostgresTestBase {

    @Autowired
    MockMvc mvc;

    // ---------- helpers ----------

    private ResultActions postJson(String url, String json) throws Exception {
        return mvc.perform(post(url).contentType(MediaType.APPLICATION_JSON).content(json));
    }

    private static String uniqueEmail() {
        return "user-" + UUID.randomUUID() + "@example.com";
    }

    private static String uniquePhone() {
        long n = Math.abs(UUID.randomUUID().getMostSignificantBits()) % 10_000_000_000L;
        return "+7" + String.format("%010d", n);
    }

    private String register(String email) throws Exception {
        return postJson("/api/v1/auth/register",
                "{\"email\":\"" + email + "\",\"password\":\"password123\",\"fullName\":\"Тест Тестов\"}")
                .andExpect(status().isCreated())
                .andReturn().getResponse().getContentAsString();
    }

    private static String field(String json, String path) {
        return JsonPath.read(json, path);
    }

    // ---------- email + пароль ----------

    @Test
    void registerLoginMeRefreshLogout() throws Exception {
        String email = uniqueEmail();
        String reg = register(email);
        assertEquals(email, field(reg, "$.user.email"));

        String login = postJson("/api/v1/auth/login", "{\"email\":\"" + email.toUpperCase() + "\",\"password\":\"password123\"}")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.isNewUser").value(false))
                .andExpect(jsonPath("$.user.roles").value(hasItem("CLIENT")))
                .andReturn().getResponse().getContentAsString();

        mvc.perform(get("/api/v1/me").header("Authorization", "Bearer " + field(login, "$.accessToken")))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.email").value(email))
                .andExpect(jsonPath("$.fullName").value("Тест Тестов"));

        String refreshed = postJson("/api/v1/auth/refresh",
                "{\"refreshToken\":\"" + field(login, "$.refreshToken") + "\"}")
                .andExpect(status().isOk())
                .andReturn().getResponse().getContentAsString();

        postJson("/api/v1/auth/logout", "{\"refreshToken\":\"" + field(refreshed, "$.refreshToken") + "\"}")
                .andExpect(status().isNoContent());
        // после выхода этот refresh-токен больше не работает
        postJson("/api/v1/auth/refresh", "{\"refreshToken\":\"" + field(refreshed, "$.refreshToken") + "\"}")
                .andExpect(status().isUnauthorized());
    }

    @Test
    void reusedRefreshTokenKillsAllSessions() throws Exception {
        String reg = register(uniqueEmail());
        String first = field(reg, "$.refreshToken");

        String second = postJson("/api/v1/auth/refresh", "{\"refreshToken\":\"" + first + "\"}")
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString();

        // кто-то повторно предъявляет уже использованный токен
        postJson("/api/v1/auth/refresh", "{\"refreshToken\":\"" + first + "\"}")
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("REFRESH_TOKEN_REUSED"));

        // и свежий токен тоже мёртв: сессии закрыты
        postJson("/api/v1/auth/refresh", "{\"refreshToken\":\"" + field(second, "$.refreshToken") + "\"}")
                .andExpect(status().isUnauthorized());
    }

    @Test
    void duplicateEmailAndWrongPassword() throws Exception {
        String email = uniqueEmail();
        register(email);

        postJson("/api/v1/auth/register",
                "{\"email\":\"" + email.toUpperCase() + "\",\"password\":\"password123\",\"fullName\":\"Двойник\"}")
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("EMAIL_TAKEN"));

        postJson("/api/v1/auth/login", "{\"email\":\"" + email + "\",\"password\":\"wrong-password\"}")
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("INVALID_CREDENTIALS"));
        postJson("/api/v1/auth/login", "{\"email\":\"nobody@example.com\",\"password\":\"password123\"}")
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("INVALID_CREDENTIALS"));
    }

    @Test
    void validationErrorsAreReported() throws Exception {
        postJson("/api/v1/auth/register", "{\"email\":\"not-an-email\",\"password\":\"short\",\"fullName\":\"\"}")
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value("VALIDATION_FAILED"));
        postJson("/api/v1/auth/login", "{broken json")
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value("MALFORMED_REQUEST"));
    }

    // ---------- SMS-код ----------

    @Test
    void otpCreatesClientThenSecondLoginIsNotNew() throws Exception {
        String phone = uniquePhone();

        postJson("/api/v1/auth/otp/request", "{\"phone\":\"" + phone + "\"}").andExpect(status().isNoContent());
        postJson("/api/v1/auth/otp/verify", "{\"phone\":\"" + phone + "\",\"code\":\"123456\",\"fullName\":\"Айдар\"}")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.isNewUser").value(true))
                .andExpect(jsonPath("$.user.phone").value(phone))
                .andExpect(jsonPath("$.user.roles").value(hasItem("CLIENT")));

        // код одноразовый: повторный verify тем же кодом не проходит
        postJson("/api/v1/auth/otp/verify", "{\"phone\":\"" + phone + "\",\"code\":\"123456\"}")
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value("OTP_INVALID"));

        // следующий вход с новым кодом: пользователь уже существует, имя не нужно
        postJson("/api/v1/auth/otp/request", "{\"phone\":\"" + phone + "\"}").andExpect(status().isNoContent());
        postJson("/api/v1/auth/otp/verify", "{\"phone\":\"" + phone + "\",\"code\":\"123456\"}")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.isNewUser").value(false))
                .andExpect(jsonPath("$.user.fullName").value("Айдар"));
    }

    @Test
    void newPhoneWithoutNameIsRejected() throws Exception {
        String phone = uniquePhone();
        postJson("/api/v1/auth/otp/request", "{\"phone\":\"" + phone + "\"}").andExpect(status().isNoContent());
        postJson("/api/v1/auth/otp/verify", "{\"phone\":\"" + phone + "\",\"code\":\"123456\"}")
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value("FULL_NAME_REQUIRED"));
    }

    @Test
    void wrongCodeLocksAfterFiveAttempts() throws Exception {
        String phone = uniquePhone();
        postJson("/api/v1/auth/otp/request", "{\"phone\":\"" + phone + "\"}").andExpect(status().isNoContent());

        for (int i = 0; i < 5; i++) {
            postJson("/api/v1/auth/otp/verify", "{\"phone\":\"" + phone + "\",\"code\":\"000000\",\"fullName\":\"X\"}")
                    .andExpect(status().isBadRequest())
                    .andExpect(jsonPath("$.code").value("OTP_INVALID"));
        }
        // даже правильный код после 5 неудач больше не принимается
        postJson("/api/v1/auth/otp/verify", "{\"phone\":\"" + phone + "\",\"code\":\"123456\",\"fullName\":\"X\"}")
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.code").value("OTP_ATTEMPTS_EXCEEDED"));
    }

    @Test
    void otpRequestIsRateLimitedAndPhoneIsValidated() throws Exception {
        String phone = uniquePhone();
        for (int i = 0; i < 5; i++) {   // hourly-limit = 5
            postJson("/api/v1/auth/otp/request", "{\"phone\":\"" + phone + "\"}").andExpect(status().isNoContent());
        }
        postJson("/api/v1/auth/otp/request", "{\"phone\":\"" + phone + "\"}")
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.code").value("OTP_LIMIT_EXCEEDED"));

        postJson("/api/v1/auth/otp/request", "{\"phone\":\"12345\"}")
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value("INVALID_PHONE"));
    }

    // ---------- права доступа ----------

    @Test
    void protectedEndpointsRequireTokenAndRole() throws Exception {
        mvc.perform(get("/api/v1/me")).andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("UNAUTHORIZED"));
        mvc.perform(get("/api/v1/me").header("Authorization", "Bearer garbage"))
                .andExpect(status().isUnauthorized());

        String token = field(register(uniqueEmail()), "$.accessToken");
        // обычный клиент не пускается в админку
        mvc.perform(get("/api/v1/admin/dashboard").header("Authorization", "Bearer " + token))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value("FORBIDDEN"));
        // неизвестный путь для авторизованного: 404, а не 500
        mvc.perform(get("/api/v1/nothing-here").header("Authorization", "Bearer " + token))
                .andExpect(status().isNotFound());
    }
}
