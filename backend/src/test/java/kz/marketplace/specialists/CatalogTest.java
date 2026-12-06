package kz.marketplace.specialists;

import static org.hamcrest.Matchers.hasItem;
import static org.hamcrest.Matchers.not;
import static org.hamcrest.Matchers.nullValue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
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
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.web.servlet.MockMvc;

@SpringBootTest
@AutoConfigureMockMvc
class CatalogTest extends EmbeddedPostgresTestBase {

    @Autowired MockMvc mvc;
    @Autowired JdbcTemplate jdbc;

    /** Создаёт мастера напрямую в БД: каталог читает только готовые данные. */
    private UUID specialist(String name, String status, int categoryId, int rsum, int rcnt) {
        UUID id = UUID.randomUUID();
        jdbc.update("INSERT INTO users(id, email, full_name, password_hash) VALUES (?, ?, ?, 'x')",
                id, "cat-" + id + "@example.com", name);
        int cityId = jdbc.queryForObject("SELECT min(id) FROM cities", Integer.class);
        jdbc.update("INSERT INTO specialist_profiles(user_id, city_id, bio, experience_years, hourly_rate_from, "
                + "moderation_status) VALUES (?, ?, 'О себе', 6, 4000, ?)", id, cityId, status);
        jdbc.update("INSERT INTO specialist_categories(user_id, service_category_id) VALUES (?, ?)", id, categoryId);
        if (rcnt > 0) {
            jdbc.update("INSERT INTO user_rating_stats(user_id, role, rating_sum, rating_count) "
                    + "VALUES (?, 'SPECIALIST', ?, ?)", id, rsum, rcnt);
        }
        return id;
    }

    private int categoryId(String slug) {
        return jdbc.queryForObject("SELECT id FROM service_categories WHERE slug = ?", Integer.class, slug);
    }

    @Test
    void catalogShowsOnlyApprovedAndHidesContacts() throws Exception {
        int plumber = categoryId("plumber");
        UUID ok = specialist("Каталог Одобренный", "APPROVED", plumber, 9, 2);
        UUID pending = specialist("Каталог Ожидающий", "PENDING", plumber, 0, 0);

        // без токена
        String body = mvc.perform(get("/api/v1/specialists").param("q", "Каталог"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.items[*].userId").value(hasItem(ok.toString())))
                .andExpect(jsonPath("$.items[*].userId").value(not(hasItem(pending.toString()))))
                .andReturn().getResponse().getContentAsString();
        // контактов в публичной выдаче нет
        org.junit.jupiter.api.Assertions.assertFalse(body.contains("email"));
        org.junit.jupiter.api.Assertions.assertFalse(body.contains("phone"));

        mvc.perform(get("/api/v1/specialists/" + ok))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.fullName").value("Каталог Одобренный"))
                .andExpect(jsonPath("$.ratingAvg").value(4.5))
                .andExpect(jsonPath("$.ratingCount").value(2))
                .andExpect(jsonPath("$.categoryNames[0]").value("Сантехник"));
        mvc.perform(get("/api/v1/specialists/" + pending)).andExpect(status().isNotFound());
        mvc.perform(get("/api/v1/specialists/" + UUID.randomUUID())).andExpect(status().isNotFound());
    }

    @Test
    void filtersByCategoryAndRanksByRating() throws Exception {
        int electrician = categoryId("electrician");
        UUID best = specialist("Ранг Лучший", "APPROVED", electrician, 50, 10);
        UUID none = specialist("Ранг Без оценок", "APPROVED", electrician, 0, 0);
        UUID other = specialist("Ранг Другой", "APPROVED", categoryId("finishing"), 50, 10);

        var res = mvc.perform(get("/api/v1/specialists").param("categoryId", String.valueOf(electrician))
                        .param("q", "Ранг"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.items[*].userId").value(not(hasItem(other.toString()))))
                .andExpect(jsonPath("$.items[0].userId").value(best.toString()))
                .andExpect(jsonPath("$.items[1].userId").value(none.toString()))
                .andExpect(jsonPath("$.items[1].ratingAvg").value(nullValue()))
                .andReturn();
        org.junit.jupiter.api.Assertions.assertEquals(2, (int) JsonPath.read(
                res.getResponse().getContentAsString(), "$.totalItems"));
    }

    @Test
    void searchTreatsWildcardsAsText() throws Exception {
        specialist("Процент Мастер", "APPROVED", categoryId("plumber"), 0, 0);
        mvc.perform(get("/api/v1/specialists").param("q", "%"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.totalItems").value(0));
    }

    @Test
    void localizedCategoryNames() throws Exception {
        UUID id = specialist("Қазақша Мастер", "APPROVED", categoryId("finishing"), 0, 0);
        mvc.perform(get("/api/v1/specialists/" + id).header("Accept-Language", "kk"))
                .andExpect(jsonPath("$.categoryNames[0]").value("Әрлеу жұмыстары"));
    }

    @Test
    void myProfileStillRequiresAuth() throws Exception {
        mvc.perform(get("/api/v1/specialists/me")).andExpect(status().isUnauthorized());
        mvc.perform(put("/api/v1/specialists/me").contentType(MediaType.APPLICATION_JSON).content("{}"))
                .andExpect(status().isUnauthorized());
    }
}
