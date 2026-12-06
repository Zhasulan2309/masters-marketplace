package kz.marketplace.admin;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import java.util.UUID;
import kz.marketplace.EmbeddedPostgresTestBase;
import kz.marketplace.users.UserRepository;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.MockMvc;

@SpringBootTest
@AutoConfigureMockMvc
@TestPropertySource(properties = {
        "app.bootstrap.admin.email=Root.Admin@Test.local",
        "app.bootstrap.admin.password=a-long-test-password-1"
})
class AdminBootstrapTest extends EmbeddedPostgresTestBase {

    private static final String ADMIN_EMAIL = "root.admin@test.local";
    private static final String ADMIN_PASSWORD = "a-long-test-password-1";

    @Autowired MockMvc mvc;
    @Autowired AdminBootstrap bootstrap;
    @Autowired UserRepository users;

    private String login(String email, String password) throws Exception {
        return mvc.perform(post("/api/v1/auth/login").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"email\":\"" + email + "\",\"password\":\"" + password + "\"}"))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
    }

    @Test
    void adminIsCreatedAtStartupAndCanLogIn() throws Exception {
        String body = login(ADMIN_EMAIL, ADMIN_PASSWORD);

        assertTrue(JsonPath.<java.util.List<String>>read(body, "$.user.roles").contains("ADMIN"));
        String token = JsonPath.read(body, "$.accessToken");

        // админ проходит проверку роли и получает сводку
        mvc.perform(get("/api/v1/admin/dashboard").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.pendingSpecialists").exists());
    }

    @Test
    void secondRunIsIdempotent() {
        long before = users.count();
        bootstrap.ensureAdmin(ADMIN_EMAIL, ADMIN_PASSWORD, "Администратор");
        bootstrap.onReady();
        assertEquals(before, users.count());
    }

    @Test
    void existingUserGetsAdminRoleWithoutPasswordChange() throws Exception {
        String email = "promote-" + UUID.randomUUID() + "@example.com";
        mvc.perform(post("/api/v1/auth/register").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"email\":\"" + email + "\",\"password\":\"original-password\",\"fullName\":\"Обычный\"}"))
                .andExpect(status().isCreated());

        bootstrap.ensureAdmin(email, "some-other-long-password", "Не используется");

        // роль выдана, а пароль остался прежним
        String body = login(email, "original-password");
        assertTrue(JsonPath.<java.util.List<String>>read(body, "$.user.roles").contains("ADMIN"));
        mvc.perform(post("/api/v1/auth/login").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"email\":\"" + email + "\",\"password\":\"some-other-long-password\"}"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void weakPasswordIsRefused() {
        assertThrows(IllegalStateException.class,
                () -> bootstrap.ensureAdmin("weak@test.local", "short-pass", "X"));
    }
}
