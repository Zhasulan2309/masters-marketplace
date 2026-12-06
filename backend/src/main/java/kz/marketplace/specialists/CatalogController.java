package kz.marketplace.specialists;

import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.UUID;
import kz.marketplace.common.PageResponse;
import kz.marketplace.common.error.ApiException;
import org.springframework.context.i18n.LocaleContextHolder;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * Публичный каталог мастеров: только одобренные анкеты, без контактов и документов.
 * Названия города и категорий отдаются на языке из Accept-Language (kk, иначе ru).
 */
@RestController
@RequestMapping("/api/v1/specialists")
public class CatalogController {

    public record CatalogItem(UUID userId, String fullName, String cityName, List<String> categoryNames,
                              Integer experienceYears, BigDecimal hourlyRateFrom, boolean isAvailable,
                              Double ratingAvg, int ratingCount) {
    }

    public record CatalogDetail(UUID userId, String fullName, String cityName, List<String> categoryNames,
                                String bio, Integer experienceYears, BigDecimal hourlyRateFrom,
                                boolean isAvailable, Double ratingAvg, int ratingCount) {
    }

    private static final String BASE = """
            FROM specialist_profiles sp
            JOIN users u ON u.id = sp.user_id AND u.status = 'ACTIVE'
            JOIN cities c ON c.id = sp.city_id
            LEFT JOIN user_rating_stats rs ON rs.user_id = sp.user_id AND rs.role = 'SPECIALIST'
            WHERE sp.moderation_status = 'APPROVED'
            """;

    private final JdbcTemplate jdbc;

    public CatalogController(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    @GetMapping
    public PageResponse<CatalogItem> list(@RequestParam(required = false) Integer cityId,
                                          @RequestParam(required = false) Integer categoryId,
                                          @RequestParam(required = false) String q,
                                          @RequestParam(defaultValue = "0") int page,
                                          @RequestParam(defaultValue = "20") int size) {
        int pageNo = Math.max(page, 0);
        int pageSize = Math.min(Math.max(size, 1), 50);
        boolean kk = isKazakh();

        StringBuilder where = new StringBuilder();
        List<Object> args = new ArrayList<>();
        if (cityId != null) {
            where.append(" AND sp.city_id = ?");
            args.add(cityId);
        }
        if (categoryId != null) {
            where.append(" AND EXISTS (SELECT 1 FROM specialist_categories sc "
                    + "WHERE sc.user_id = sp.user_id AND sc.service_category_id = ?)");
            args.add(categoryId);
        }
        if (q != null && !q.isBlank()) {
            where.append(" AND u.full_name ILIKE ? ESCAPE '\\'");
            args.add("%" + q.trim().replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_") + "%");
        }

        Long total = jdbc.queryForObject("SELECT count(*) " + BASE + where, Long.class, args.toArray());
        long totalItems = total == null ? 0 : total;

        List<Object> pageArgs = new ArrayList<>(args);
        pageArgs.add(pageSize);
        pageArgs.add((long) pageNo * pageSize);
        // Сначала с лучшим средним рейтингом и большим числом оценок; без оценок — в конце
        List<Row> rows = jdbc.query("""
                SELECT sp.user_id, u.full_name, %s AS city_name, sp.bio, sp.experience_years, sp.hourly_rate_from,
                       sp.is_available, COALESCE(rs.rating_sum, 0) AS rsum, COALESCE(rs.rating_count, 0) AS rcnt
                """.formatted(kk ? "c.name_kk" : "c.name_ru") + BASE + where + """
                 ORDER BY (CASE WHEN COALESCE(rs.rating_count, 0) = 0 THEN 0
                                ELSE rs.rating_sum::float / rs.rating_count END) DESC,
                          COALESCE(rs.rating_count, 0) DESC, sp.experience_years DESC NULLS LAST, sp.user_id
                 LIMIT ? OFFSET ?
                """, (rs, i) -> new Row(rs.getObject("user_id", UUID.class), rs.getString("full_name"),
                rs.getString("city_name"), rs.getString("bio"), (Integer) rs.getObject("experience_years"),
                rs.getBigDecimal("hourly_rate_from"), rs.getBoolean("is_available"),
                rs.getInt("rsum"), rs.getInt("rcnt")), pageArgs.toArray());

        List<CatalogItem> items = rows.stream().map(r -> new CatalogItem(r.id, r.name, r.city,
                categoryNames(r.id, kk), r.years, r.rate, r.available, avg(r), r.rcnt)).toList();
        return PageResponse.of(new PageImpl<>(items, PageRequest.of(pageNo, pageSize), totalItems), items);
    }

    @GetMapping("/{id}")
    public CatalogDetail get(@PathVariable UUID id) {
        boolean kk = isKazakh();
        List<Row> rows = jdbc.query("""
                SELECT sp.user_id, u.full_name, %s AS city_name, sp.bio, sp.experience_years, sp.hourly_rate_from,
                       sp.is_available, COALESCE(rs.rating_sum, 0) AS rsum, COALESCE(rs.rating_count, 0) AS rcnt
                """.formatted(kk ? "c.name_kk" : "c.name_ru") + BASE + " AND sp.user_id = ?",
                (rs, i) -> new Row(rs.getObject("user_id", UUID.class), rs.getString("full_name"),
                        rs.getString("city_name"), rs.getString("bio"), (Integer) rs.getObject("experience_years"),
                        rs.getBigDecimal("hourly_rate_from"), rs.getBoolean("is_available"),
                        rs.getInt("rsum"), rs.getInt("rcnt")), id);
        if (rows.isEmpty()) throw ApiException.notFound("SPECIALIST_NOT_FOUND", "Мастер не найден");
        Row r = rows.get(0);
        return new CatalogDetail(r.id, r.name, r.city, categoryNames(r.id, kk), r.bio, r.years, r.rate,
                r.available, avg(r), r.rcnt);
    }

    private List<String> categoryNames(UUID userId, boolean kk) {
        return jdbc.queryForList("SELECT " + (kk ? "s.name_kk" : "s.name_ru")
                + " FROM specialist_categories sc JOIN service_categories s ON s.id = sc.service_category_id"
                + " WHERE sc.user_id = ? ORDER BY s.sort_order, s.id", String.class, userId);
    }

    private static Double avg(Row r) {
        return r.rcnt == 0 ? null : Math.round(r.rsum * 10.0 / r.rcnt) / 10.0;
    }

    private static boolean isKazakh() {
        return "kk".equals(LocaleContextHolder.getLocale().getLanguage().toLowerCase(Locale.ROOT));
    }

    private record Row(UUID id, String name, String city, String bio, Integer years, BigDecimal rate,
                       boolean available, int rsum, int rcnt) {
    }
}
