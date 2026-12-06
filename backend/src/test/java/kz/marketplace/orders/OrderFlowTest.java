package kz.marketplace.orders;

import static org.hamcrest.Matchers.everyItem;
import static org.hamcrest.Matchers.hasItem;
import static org.hamcrest.Matchers.hasSize;
import static org.hamcrest.Matchers.not;
import static org.hamcrest.Matchers.nullValue;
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
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

@SpringBootTest
@AutoConfigureMockMvc
class OrderFlowTest extends EmbeddedPostgresTestBase {

    @Autowired MockMvc mvc;
    @Autowired JdbcTemplate jdbc;

    // ---------- helpers ----------

    private record Account(String token, String id) {
    }

    private ResultActions send(MockHttpServletRequestBuilder req, String token, String json) throws Exception {
        if (token != null) req.header("Authorization", "Bearer " + token);
        if (json != null) req.contentType(MediaType.APPLICATION_JSON).content(json);
        return mvc.perform(req);
    }

    private Account register(String name) throws Exception {
        String email = "ord-" + UUID.randomUUID() + "@example.com";
        String body = send(post("/api/v1/auth/register"), null,
                "{\"email\":\"" + email + "\",\"password\":\"password123\",\"fullName\":\"" + name + "\"}")
                .andExpect(status().isCreated()).andReturn().getResponse().getContentAsString();
        String token = JsonPath.read(body, "$.accessToken");
        String id = jdbc.queryForObject("SELECT id::text FROM users WHERE email = ?", String.class, email);
        return new Account(token, id);
    }

    private int cityId() {
        return jdbc.queryForObject("SELECT min(id) FROM cities", Integer.class);
    }

    private int categoryId(String slug) {
        return jdbc.queryForObject("SELECT id FROM service_categories WHERE slug = ?", Integer.class, slug);
    }

    /** Одобренный мастер в первом городе с указанной категорией. Доступ — обычный токен пользователя. */
    private Account approvedSpecialist(String name, String slug) throws Exception {
        Account a = register(name);
        jdbc.update("INSERT INTO specialist_profiles(user_id, city_id, moderation_status) VALUES (?::uuid, ?, 'APPROVED')",
                a.id, cityId());
        jdbc.update("INSERT INTO specialist_categories(user_id, service_category_id) VALUES (?::uuid, ?)",
                a.id, categoryId(slug));
        return a;
    }

    private String orderJson(String slug) {
        return "{\"serviceCategoryId\":" + categoryId(slug) + ",\"title\":\"Течёт кран\",\"description\":\"Кухня\","
                + "\"cityId\":" + cityId() + ",\"street\":\"ул. Абая 1, кв. 5\",\"budgetFrom\":3000,\"budgetTo\":9000}";
    }

    private String createOrder(Account client, String slug) throws Exception {
        String body = send(post("/api/v1/orders"), client.token, orderJson(slug))
                .andExpect(status().isCreated()).andReturn().getResponse().getContentAsString();
        return JsonPath.read(body, "$.id");
    }

    private String bid(Account specialist, String orderId, int price) throws Exception {
        String body = send(post("/api/v1/orders/" + orderId + "/bids"), specialist.token,
                "{\"price\":" + price + ",\"estimatedHours\":2,\"message\":\"Сделаю быстро\"}")
                .andExpect(status().isCreated()).andReturn().getResponse().getContentAsString();
        return JsonPath.read(body, "$.id");
    }

    // ---------- тесты ----------

    @Test
    void ordersRequireAuth() throws Exception {
        mvc.perform(get("/api/v1/orders")).andExpect(status().isUnauthorized());
        mvc.perform(post("/api/v1/orders").contentType(MediaType.APPLICATION_JSON).content("{}"))
                .andExpect(status().isUnauthorized());
    }

    @Test
    void createValidatesInput() throws Exception {
        Account client = register("Клиент");
        send(post("/api/v1/orders"), client.token, "{\"title\":\"\"}").andExpect(status().isBadRequest());
        send(post("/api/v1/orders"), client.token,
                orderJson("plumber").replace("\"budgetFrom\":3000,\"budgetTo\":9000", "\"budgetFrom\":9000,\"budgetTo\":3000"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value("INVALID_BUDGET"));
        send(post("/api/v1/orders"), client.token, orderJson("plumber").replace("\"cityId\":" + cityId(), "\"cityId\":9999"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value("INVALID_CITY"));
    }

    @Test
    void fullFlowBidAcceptAndVisibility() throws Exception {
        Account client = register("Клиент Анна");
        Account cheap = approvedSpecialist("Мастер Дёшево", "plumber");
        Account pricey = approvedSpecialist("Мастер Дорого", "plumber");
        Account electrician = approvedSpecialist("Электрик", "electrician");
        Account stranger = register("Посторонний");

        String orderId = createOrder(client, "plumber");

        // клиент видит свою заявку с точным адресом
        send(get("/api/v1/orders/" + orderId), client.token, null)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("OPEN"))
                .andExpect(jsonPath("$.street").value("ул. Абая 1, кв. 5"))
                .andExpect(jsonPath("$.categoryName").value("Сантехник"));

        // в ленте у сантехников есть, у электрика нет; адрес скрыт
        send(get("/api/v1/orders/feed"), cheap.token, null)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.items[*].id").value(hasItem(orderId)))
                .andExpect(jsonPath("$.items[*].street").value(everyItem(nullValue())));
        send(get("/api/v1/orders/feed"), electrician.token, null)
                .andExpect(jsonPath("$.items[*].id").value(not(hasItem(orderId))));
        // посторонний (не мастер) ленту и чужую заявку не видит
        send(get("/api/v1/orders/feed"), stranger.token, null).andExpect(status().isForbidden());
        send(get("/api/v1/orders/" + orderId), stranger.token, null).andExpect(status().isNotFound());

        String cheapBid = bid(cheap, orderId, 5000);
        String priceyBid = bid(pricey, orderId, 8000);

        // повторный отклик, отклик на свою заявку, отклик неодобренного — отказ
        send(post("/api/v1/orders/" + orderId + "/bids"), cheap.token, "{\"price\":4000}")
                .andExpect(status().isConflict()).andExpect(jsonPath("$.code").value("BID_EXISTS"));
        send(post("/api/v1/orders/" + orderId + "/bids"), stranger.token, "{\"price\":4000}")
                .andExpect(status().isForbidden());

        // клиент видит отклики, самый дешёвый сверху; чужой отклики не видит
        send(get("/api/v1/orders/" + orderId + "/bids"), client.token, null)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$", hasSize(2)))
                .andExpect(jsonPath("$[0].id").value(cheapBid))
                .andExpect(jsonPath("$[0].specialistName").value("Мастер Дёшево"));
        send(get("/api/v1/orders/" + orderId + "/bids"), cheap.token, null).andExpect(status().isNotFound());

        // мастер видит свой отклик в заявке, но адрес пока скрыт
        send(get("/api/v1/orders/" + orderId), cheap.token, null)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.myBid.id").value(cheapBid))
                .andExpect(jsonPath("$.street").value(nullValue()));

        // чужой клиент принять отклик не может
        send(post("/api/v1/bids/" + cheapBid + "/accept"), stranger.token, null).andExpect(status().isNotFound());

        // принятие: заявка ASSIGNED, цена и комиссия зафиксированы
        send(post("/api/v1/bids/" + cheapBid + "/accept"), client.token, null)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("ASSIGNED"))
                .andExpect(jsonPath("$.specialistId").value(cheap.id))
                .andExpect(jsonPath("$.finalPrice").value(5000.0))
                .andExpect(jsonPath("$.commissionPercent").value(10.0))
                .andExpect(jsonPath("$.commissionAmount").value(500.0));

        // второй раз и другой отклик уже нельзя
        send(post("/api/v1/bids/" + cheapBid + "/accept"), client.token, null).andExpect(status().isConflict());
        send(post("/api/v1/bids/" + priceyBid + "/accept"), client.token, null).andExpect(status().isConflict());

        // выбранному мастеру адрес открылся; проигравший отклик отклонён
        send(get("/api/v1/orders/" + orderId), cheap.token, null)
                .andExpect(jsonPath("$.street").value("ул. Абая 1, кв. 5"));
        send(get("/api/v1/bids/mine"), pricey.token, null)
                .andExpect(jsonPath("$.items[0].status").value("REJECTED"));
        send(get("/api/v1/orders?as=specialist"), cheap.token, null)
                .andExpect(jsonPath("$.items[*].id").value(hasItem(orderId)));

        // заявка ушла из ленты, новые отклики не принимаются
        send(get("/api/v1/orders/feed"), electrician.token, null);
        send(post("/api/v1/orders/" + orderId + "/bids"), approvedSpecialist("Поздний", "plumber").token,
                "{\"price\":1000}").andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("ORDER_NOT_OPEN"));
    }

    @Test
    void withdrawnBidCannotBeAccepted() throws Exception {
        Account client = register("Клиент");
        Account master = approvedSpecialist("Мастер", "plumber");
        String orderId = createOrder(client, "plumber");
        String bidId = bid(master, orderId, 4000);

        send(post("/api/v1/bids/" + bidId + "/withdraw"), master.token, null).andExpect(status().isNoContent());
        send(get("/api/v1/orders/" + orderId + "/bids"), client.token, null).andExpect(jsonPath("$", hasSize(0)));
        send(post("/api/v1/bids/" + bidId + "/accept"), client.token, null).andExpect(status().isConflict());
    }

    @Test
    void cancelRejectsPendingBids() throws Exception {
        Account client = register("Клиент");
        Account master = approvedSpecialist("Мастер", "plumber");
        String orderId = createOrder(client, "plumber");
        bid(master, orderId, 4000);

        send(post("/api/v1/orders/" + orderId + "/cancel"), master.token, "{\"reason\":\"x\"}")
                .andExpect(status().isNotFound());
        send(post("/api/v1/orders/" + orderId + "/cancel"), client.token, "{\"reason\":\"Передумал\"}")
                .andExpect(status().isOk()).andExpect(jsonPath("$.status").value("CANCELLED"));
        send(get("/api/v1/bids/mine"), master.token, null)
                .andExpect(jsonPath("$.items[0].status").value("REJECTED"));
        send(post("/api/v1/orders/" + orderId + "/cancel"), client.token, null).andExpect(status().isConflict());
    }

    @Test
    void clientListsOwnOrdersWithStatusFilter() throws Exception {
        Account client = register("Клиент");
        String a = createOrder(client, "plumber");
        String b = createOrder(client, "electrician");
        send(post("/api/v1/orders/" + b + "/cancel"), client.token, null).andExpect(status().isOk());

        send(get("/api/v1/orders"), client.token, null)
                .andExpect(jsonPath("$.totalItems").value(2));
        send(get("/api/v1/orders?status=OPEN"), client.token, null)
                .andExpect(jsonPath("$.totalItems").value(1))
                .andExpect(jsonPath("$.items[0].id").value(a));
    }
}
