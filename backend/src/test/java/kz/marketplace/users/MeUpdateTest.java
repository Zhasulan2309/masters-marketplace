package kz.marketplace.users;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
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
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;

@SpringBootTest
@AutoConfigureMockMvc
class MeUpdateTest extends EmbeddedPostgresTestBase {

    @Autowired
    MockMvc mvc;

    private static String uniqueEmail() {
        return "me-" + UUID.randomUUID() + "@example.com";
    }

    /** Регистрирует пользователя и возвращает его access-токен. */
    private String registerAndGetToken(String email) throws Exception {
        String body = mvc.perform(post("/api/v1/auth/register").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"email\":\"" + email + "\",\"password\":\"password123\",\"fullName\":\"Старое Имя\"}"))
                .andExpect(status().isCreated()).andReturn().getResponse().getContentAsString();
        return JsonPath.read(body, "$.accessToken");
    }

    private ResultActions patchMe(String token, String json) throws Exception {
        return mvc.perform(patch("/api/v1/me").header("Authorization", "Bearer " + token)
                .contentType(MediaType.APPLICATION_JSON).content(json));
    }

    @Test
    void updatesNameAndLocaleAndKeepsOtherFields() throws Exception {
        String email = uniqueEmail();
        String token = registerAndGetToken(email);

        patchMe(token, "{\"fullName\":\"  Новое Имя  \",\"locale\":\"kk\"}")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.fullName").value("Новое Имя"))
                .andExpect(jsonPath("$.locale").value("kk"))
                .andExpect(jsonPath("$.email").value(email));

        // изменения сохранились в БД, а не только вернулись в ответе
        mvc.perform(get("/api/v1/me").header("Authorization", "Bearer " + token))
                .andExpect(jsonPath("$.fullName").value("Новое Имя"))
                .andExpect(jsonPath("$.locale").value("kk"));
    }

    @Test
    void emptyPatchChangesNothing() throws Exception {
        String token = registerAndGetToken(uniqueEmail());
        patchMe(token, "{}")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.fullName").value("Старое Имя"))
                .andExpect(jsonPath("$.locale").value("ru"));
    }

    @Test
    void changesEmailToLowercaseAndRejectsTakenOne() throws Exception {
        String other = uniqueEmail();
        registerAndGetToken(other);
        String token = registerAndGetToken(uniqueEmail());

        patchMe(token, "{\"email\":\"" + other.toUpperCase() + "\"}")
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("EMAIL_TAKEN"));

        String free = uniqueEmail();
        patchMe(token, "{\"email\":\"" + free.toUpperCase() + "\"}")
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.email").value(free));
    }

    @Test
    void rejectsInvalidValues() throws Exception {
        String token = registerAndGetToken(uniqueEmail());
        patchMe(token, "{\"locale\":\"en\"}").andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value("VALIDATION_FAILED"));
        patchMe(token, "{\"fullName\":\"   \"}").andExpect(status().isBadRequest());
        patchMe(token, "{\"email\":\"not-an-email\"}").andExpect(status().isBadRequest());
    }

    @Test
    void requiresAuthentication() throws Exception {
        mvc.perform(patch("/api/v1/me").contentType(MediaType.APPLICATION_JSON).content("{}"))
                .andExpect(status().isUnauthorized());
    }
}
