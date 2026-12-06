package kz.marketplace.specialists;

import static org.hamcrest.Matchers.hasItem;
import static org.hamcrest.Matchers.hasSize;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.jayway.jsonpath.JsonPath;
import java.net.URI;
import java.util.List;
import java.util.UUID;
import kz.marketplace.EmbeddedPostgresTestBase;
import kz.marketplace.files.StorageService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.http.MediaType;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;
import software.amazon.awssdk.services.s3.model.HeadObjectResponse;

@SpringBootTest
@AutoConfigureMockMvc
@TestPropertySource(properties = {
        "app.bootstrap.admin.email=moderator@test.local",
        "app.bootstrap.admin.password=a-long-test-password-1"
})
class SpecialistFlowTest extends EmbeddedPostgresTestBase {

    @Autowired MockMvc mvc;

    /** Настоящего MinIO в тестах нет, поэтому хранилище подменяем. */
    @MockBean StorageService storage;

    @BeforeEach
    void stubStorage() throws Exception {
        when(storage.presignUpload(anyString(), anyString(), anyString(), anyLong()))
                .thenReturn(URI.create("http://localhost:9000/upload-here").toURL());
        when(storage.presignDownload(anyString(), anyString(), any()))
                .thenReturn(URI.create("http://localhost:9000/download-here").toURL());
    }

    // ---------- helpers ----------

    private ResultActions send(MockHttpServletRequestBuilder req, String token, String json) throws Exception {
        if (token != null) req.header("Authorization", "Bearer " + token);
        if (json != null) req.contentType(MediaType.APPLICATION_JSON).content(json);
        return mvc.perform(req);
    }

    private String registerToken() throws Exception {
        String email = "spec-" + UUID.randomUUID() + "@example.com";
        String body = send(post("/api/v1/auth/register"), null,
                "{\"email\":\"" + email + "\",\"password\":\"password123\",\"fullName\":\"Мастер Тест\"}")
                .andExpect(status().isCreated()).andReturn().getResponse().getContentAsString();
        return JsonPath.read(body, "$.accessToken");
    }

    private String adminToken() throws Exception {
        String body = send(post("/api/v1/auth/login"), null,
                "{\"email\":\"moderator@test.local\",\"password\":\"a-long-test-password-1\"}")
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
        return JsonPath.read(body, "$.accessToken");
    }

    private int firstCityId() throws Exception {
        return JsonPath.read(mvc.perform(get("/api/v1/cities")).andReturn().getResponse().getContentAsString(), "$[0].id");
    }

    private List<Integer> categoryIds() throws Exception {
        return JsonPath.read(mvc.perform(get("/api/v1/service-categories")).andReturn().getResponse().getContentAsString(), "$[*].id");
    }

    private String profileJson(int cityId, int categoryId) {
        return "{\"cityId\":" + cityId + ",\"categoryIds\":[" + categoryId + "],\"bio\":\"Опыт 5 лет\","
                + "\"experienceYears\":5,\"hourlyRateFrom\":4000}";
    }

    /** Создаёт профиль, загружает и подтверждает документ, добавляет его. Возвращает id мастера. */
    private String createProfileWithDocument(String token) throws Exception {
        String profile = send(put("/api/v1/specialists/me"), token, profileJson(firstCityId(), categoryIds().get(0)))
                .andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
        String fileId = uploadedFile(token, "image/png", 1000);
        send(post("/api/v1/specialists/me/documents"), token,
                "{\"docType\":\"ID_CARD\",\"fileId\":\"" + fileId + "\"}").andExpect(status().isCreated());
        return JsonPath.read(profile, "$.userId");
    }

    private String uploadedFile(String token, String contentType, long size) throws Exception {
        MvcResult r = send(post("/api/v1/files/upload-url"), token,
                "{\"contentType\":\"" + contentType + "\",\"sizeBytes\":" + size + ",\"purpose\":\"SPECIALIST_DOC\"}")
                .andExpect(status().isCreated()).andReturn();
        String fileId = JsonPath.read(r.getResponse().getContentAsString(), "$.fileId");
        when(storage.head(anyString(), anyString())).thenReturn(
                HeadObjectResponse.builder().contentLength(size).contentType(contentType).build());
        send(post("/api/v1/files/" + fileId + "/confirm"), token, null).andExpect(status().isOk());
        return fileId;
    }

    // ---------- справочники ----------

    @Test
    void dictionariesArePublicAndLocalized() throws Exception {
        mvc.perform(get("/api/v1/cities")).andExpect(status().isOk()).andExpect(jsonPath("$[0].name").exists());
        mvc.perform(get("/api/v1/service-categories"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[*].name").value(hasItem("Отделочные работы")));
        mvc.perform(get("/api/v1/service-categories").header("Accept-Language", "kk"))
                .andExpect(jsonPath("$[*].name").value(hasItem("Әрлеу жұмыстары")));
    }

    // ---------- полный путь мастера ----------

    @Test
    void fullModerationLifecycle() throws Exception {
        String token = registerToken();
        String admin = adminToken();

        // профиля ещё нет
        send(get("/api/v1/specialists/me"), token, null).andExpect(status().isNotFound());

        String id = createProfileWithDocument(token);
        send(get("/api/v1/specialists/me"), token, null)
                .andExpect(jsonPath("$.moderationStatus").value("DRAFT"))
                .andExpect(jsonPath("$.documents", hasSize(1)));

        // отправка на модерацию
        send(post("/api/v1/specialists/me/submit"), token, null)
                .andExpect(status().isOk()).andExpect(jsonPath("$.moderationStatus").value("PENDING"));
        send(post("/api/v1/specialists/me/submit"), token, null)
                .andExpect(status().isConflict()).andExpect(jsonPath("$.code").value("INVALID_STATUS"));

        // админ видит анкету в очереди вместе с контактами и документами
        send(get("/api/v1/admin/specialists?moderationStatus=PENDING&size=100"), admin, null)
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.items[?(@.userId=='" + id + "')].documents[0].docType").value(hasItem("ID_CARD")))
                .andExpect(jsonPath("$.items[?(@.userId=='" + id + "')].email").exists());

        // админ открывает документ мастера по временной ссылке
        String fileId = JsonPath.read(send(get("/api/v1/specialists/me"), token, null)
                .andReturn().getResponse().getContentAsString(), "$.documents[0].fileId");
        send(get("/api/v1/files/" + fileId + "/download-url"), admin, null)
                .andExpect(status().isOk()).andExpect(jsonPath("$.url").exists());

        // отказ без причины запрещён, с причиной проходит
        send(post("/api/v1/admin/specialists/" + id + "/moderate"), admin, "{\"decision\":\"REJECTED\"}")
                .andExpect(status().isBadRequest()).andExpect(jsonPath("$.code").value("COMMENT_REQUIRED"));
        send(post("/api/v1/admin/specialists/" + id + "/moderate"), admin,
                "{\"decision\":\"REJECTED\",\"comment\":\"Нечитаемый документ\"}")
                .andExpect(status().isOk()).andExpect(jsonPath("$.moderationStatus").value("REJECTED"));
        // повторно решить уже нельзя
        send(post("/api/v1/admin/specialists/" + id + "/moderate"), admin, "{\"decision\":\"APPROVED\"}")
                .andExpect(status().isConflict());

        // мастер видит причину, исправляет и отправляет снова
        send(get("/api/v1/specialists/me"), token, null)
                .andExpect(jsonPath("$.moderationStatus").value("REJECTED"))
                .andExpect(jsonPath("$.moderationComment").value("Нечитаемый документ"));
        send(post("/api/v1/specialists/me/submit"), token, null)
                .andExpect(status().isOk()).andExpect(jsonPath("$.moderationStatus").value("PENDING"));

        send(post("/api/v1/admin/specialists/" + id + "/moderate"), admin, "{\"decision\":\"APPROVED\"}")
                .andExpect(status().isOk()).andExpect(jsonPath("$.moderationStatus").value("APPROVED"));

        // правка описания не сбрасывает одобрение, смена специализации сбрасывает
        int city = firstCityId();
        List<Integer> cats = categoryIds();
        send(put("/api/v1/specialists/me"), token, profileJson(city, cats.get(0)).replace("Опыт 5 лет", "Новое описание"))
                .andExpect(jsonPath("$.moderationStatus").value("APPROVED"))
                .andExpect(jsonPath("$.bio").value("Новое описание"));
        send(put("/api/v1/specialists/me"), token, profileJson(city, cats.get(1)))
                .andExpect(jsonPath("$.moderationStatus").value("PENDING"));

        // решение записано в журнал
        send(get("/api/v1/admin/dashboard"), admin, null).andExpect(status().isOk());
    }

    @Test
    void submitWithoutDocumentIsRejected() throws Exception {
        String token = registerToken();
        send(put("/api/v1/specialists/me"), token, profileJson(firstCityId(), categoryIds().get(0)))
                .andExpect(status().isOk());
        send(post("/api/v1/specialists/me/submit"), token, null)
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("DOCUMENT_REQUIRED"));
    }

    @Test
    void profileValidation() throws Exception {
        String token = registerToken();
        send(put("/api/v1/specialists/me"), token, "{\"cityId\":99999,\"categoryIds\":[1]}")
                .andExpect(status().isBadRequest()).andExpect(jsonPath("$.code").value("INVALID_CITY"));
        send(put("/api/v1/specialists/me"), token, "{\"cityId\":" + firstCityId() + ",\"categoryIds\":[99999]}")
                .andExpect(status().isBadRequest()).andExpect(jsonPath("$.code").value("INVALID_CATEGORY"));
        send(put("/api/v1/specialists/me"), token, "{\"cityId\":" + firstCityId() + ",\"categoryIds\":[]}")
                .andExpect(status().isBadRequest()).andExpect(jsonPath("$.code").value("VALIDATION_FAILED"));
    }

    // ---------- права и файлы ----------

    @Test
    void adminEndpointsAreClosedToOrdinaryUsers() throws Exception {
        String token = registerToken();
        send(get("/api/v1/admin/specialists"), token, null).andExpect(status().isForbidden());
        send(post("/api/v1/admin/specialists/" + UUID.randomUUID() + "/moderate"), token, "{\"decision\":\"APPROVED\"}")
                .andExpect(status().isForbidden());
        send(get("/api/v1/admin/specialists?moderationStatus=BOGUS"), adminToken(), null)
                .andExpect(status().isBadRequest());
    }

    @Test
    void uploadRulesAreEnforced() throws Exception {
        String token = registerToken();
        // документ мастера может загружать только тот, у кого есть профиль мастера
        send(post("/api/v1/files/upload-url"), token,
                "{\"contentType\":\"image/png\",\"sizeBytes\":1000,\"purpose\":\"SPECIALIST_DOC\"}")
                .andExpect(status().isForbidden());

        send(put("/api/v1/specialists/me"), token, profileJson(firstCityId(), categoryIds().get(0))).andExpect(status().isOk());
        send(post("/api/v1/files/upload-url"), token,
                "{\"contentType\":\"application/x-msdownload\",\"sizeBytes\":1000,\"purpose\":\"SPECIALIST_DOC\"}")
                .andExpect(status().isBadRequest()).andExpect(jsonPath("$.code").value("FILE_TYPE_NOT_ALLOWED"));
        send(post("/api/v1/files/upload-url"), token,
                "{\"contentType\":\"image/png\",\"sizeBytes\":99999999,\"purpose\":\"SPECIALIST_DOC\"}")
                .andExpect(status().isBadRequest()).andExpect(jsonPath("$.code").value("FILE_TOO_LARGE"));
        // PDF разрешён только для документов
        send(post("/api/v1/files/upload-url"), token,
                "{\"contentType\":\"application/pdf\",\"sizeBytes\":1000,\"purpose\":\"AVATAR\"}")
                .andExpect(status().isBadRequest());
    }

    @Test
    void confirmChecksStorageAndOwnership() throws Exception {
        String owner = registerToken();
        send(put("/api/v1/specialists/me"), owner, profileJson(firstCityId(), categoryIds().get(0))).andExpect(status().isOk());
        String fileId = JsonPath.read(send(post("/api/v1/files/upload-url"), owner,
                "{\"contentType\":\"image/png\",\"sizeBytes\":1000,\"purpose\":\"SPECIALIST_DOC\"}")
                .andReturn().getResponse().getContentAsString(), "$.fileId");

        // файл не загружен в хранилище
        when(storage.head(anyString(), anyString())).thenReturn(null);
        send(post("/api/v1/files/" + fileId + "/confirm"), owner, null)
                .andExpect(status().isUnprocessableEntity()).andExpect(jsonPath("$.code").value("FILE_NOT_UPLOADED"));

        // загружен, но размер не тот, что заявлен
        when(storage.head(anyString(), anyString())).thenReturn(
                HeadObjectResponse.builder().contentLength(5L).contentType("image/png").build());
        send(post("/api/v1/files/" + fileId + "/confirm"), owner, null)
                .andExpect(status().isUnprocessableEntity()).andExpect(jsonPath("$.code").value("FILE_MISMATCH"));

        // чужой файл подтвердить и скачать нельзя, и мы не раскрываем, что он существует
        String stranger = registerToken();
        send(post("/api/v1/files/" + fileId + "/confirm"), stranger, null).andExpect(status().isNotFound());
        send(get("/api/v1/files/" + fileId + "/download-url"), stranger, null).andExpect(status().isNotFound());

        // неподтверждённый файл нельзя приложить как документ
        send(post("/api/v1/specialists/me/documents"), owner,
                "{\"docType\":\"ID_CARD\",\"fileId\":\"" + fileId + "\"}")
                .andExpect(status().isUnprocessableEntity()).andExpect(jsonPath("$.code").value("INVALID_FILE"));
    }
}
