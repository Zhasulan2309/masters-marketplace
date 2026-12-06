package kz.marketplace.admin;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.util.Map;
import java.util.UUID;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;

/** Журнал действий админов (таблица audit_log). Пишется в той же транзакции, что и само действие. */
@Service
public class AuditService {

    private final JdbcTemplate jdbc;
    private final ObjectMapper mapper;

    public AuditService(JdbcTemplate jdbc, ObjectMapper mapper) {
        this.jdbc = jdbc;
        this.mapper = mapper;
    }

    public void log(UUID actorId, String action, String entity, String entityId, Map<String, ?> details) {
        String json = null;
        if (details != null && !details.isEmpty()) {
            try {
                json = mapper.writeValueAsString(details);
            } catch (JsonProcessingException e) {
                throw new IllegalStateException(e);
            }
        }
        jdbc.update("insert into audit_log(actor_id, action, entity, entity_id, details) "
                + "values (?, ?, ?, ?, cast(? as jsonb))", actorId, action, entity, entityId, json);
    }
}
