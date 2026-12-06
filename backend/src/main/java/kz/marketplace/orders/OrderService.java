package kz.marketplace.orders;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import java.util.UUID;
import kz.marketplace.common.PageResponse;
import kz.marketplace.common.error.ApiException;
import kz.marketplace.orders.OrderDtos.BidDto;
import kz.marketplace.orders.OrderDtos.BidInput;
import kz.marketplace.orders.OrderDtos.OrderDto;
import kz.marketplace.orders.OrderDtos.OrderInput;
import org.springframework.context.i18n.LocaleContextHolder;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.PageRequest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Заявки и отклики. Заявка: OPEN → ASSIGNED (клиент принял отклик) или CANCELLED.
 * Дальнейшие статусы (работа, завершение, спор) добавятся отдельным этапом.
 */
@Service
public class OrderService {

    private static final BigDecimal HUNDRED = BigDecimal.valueOf(100);

    private final JdbcTemplate jdbc;

    public OrderService(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    // ------------------------------------------------------------ заявки

    @Transactional
    public OrderDto create(UUID clientId, OrderInput in) {
        if (in.budgetFrom() != null && in.budgetTo() != null && in.budgetTo().compareTo(in.budgetFrom()) < 0) {
            throw ApiException.badRequest("INVALID_BUDGET", "Максимальный бюджет меньше минимального");
        }
        if (in.scheduledAt() != null && in.scheduledAt().isBefore(Instant.now().minusSeconds(300))) {
            throw ApiException.badRequest("INVALID_DATE", "Дата выполнения в прошлом");
        }
        requireActive("cities", in.cityId(), "INVALID_CITY", "Неизвестный город");
        requireActive("service_categories", in.serviceCategoryId(), "INVALID_CATEGORY", "Неизвестная категория услуг");

        UUID id = jdbc.queryForObject("""
                INSERT INTO orders(client_id, service_category_id, title, description, city_id, street,
                                   address_details, scheduled_at, budget_from, budget_to)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?) RETURNING id
                """, UUID.class, clientId, in.serviceCategoryId(), in.title().trim(), blankToNull(in.description()),
                in.cityId(), in.street().trim(), blankToNull(in.addressDetails()),
                in.scheduledAt() == null ? null : java.sql.Timestamp.from(in.scheduledAt()),
                in.budgetFrom(), in.budgetTo());
        return get(clientId, Set.of(), id);
    }

    @Transactional(readOnly = true)
    public PageResponse<OrderDto> mine(UUID userId, boolean asSpecialist, String status, int page, int size) {
        String col = asSpecialist ? "o.specialist_id" : "o.client_id";
        StringBuilder where = new StringBuilder(" WHERE " + col + " = ?");
        List<Object> args = new ArrayList<>(List.of(userId));
        if (status != null && !status.isBlank()) {
            where.append(" AND o.status = ?");
            args.add(status);
        }
        return page(userId, where.toString(), args, "o.created_at DESC", page, size, true);
    }

    /** Открытые заявки в городе и категориях мастера, кроме его собственных. Только для одобренных мастеров. */
    @Transactional(readOnly = true)
    public PageResponse<OrderDto> feed(UUID specialistId, Integer categoryId, int page, int size) {
        requireApprovedSpecialist(specialistId);
        StringBuilder where = new StringBuilder("""
                 WHERE o.status = 'OPEN' AND o.client_id <> ?
                   AND o.city_id = (SELECT city_id FROM specialist_profiles WHERE user_id = ?)
                   AND o.service_category_id IN (SELECT service_category_id FROM specialist_categories WHERE user_id = ?)
                """);
        List<Object> args = new ArrayList<>(List.of(specialistId, specialistId, specialistId));
        if (categoryId != null) {
            where.append(" AND o.service_category_id = ?");
            args.add(categoryId);
        }
        return page(specialistId, where.toString(), args, "o.created_at DESC", page, size, false);
    }

    @Transactional(readOnly = true)
    public OrderDto get(UUID viewerId, Set<String> roles, UUID orderId) {
        Row r = loadRow(orderId);
        boolean owner = r.clientId.equals(viewerId);
        boolean admin = roles.contains("ADMIN");
        boolean assigned = viewerId.equals(r.specialistId);
        boolean hasBid = !owner && !admin && exists("SELECT 1 FROM bids WHERE order_id = ? AND specialist_id = ?",
                orderId, viewerId);
        boolean openForSpecialist = !owner && !admin && "OPEN".equals(r.status) && isApprovedSpecialist(viewerId);
        if (!owner && !admin && !assigned && !hasBid && !openForSpecialist) {
            throw notFound();
        }
        return toDto(r, owner || admin || assigned, myBid(viewerId, orderId));
    }

    @Transactional
    public OrderDto cancel(UUID userId, UUID orderId, String reason) {
        Row r = lockRow(orderId);
        if (!r.clientId.equals(userId)) throw notFound();
        if (!"OPEN".equals(r.status) && !"ASSIGNED".equals(r.status)) {
            throw ApiException.conflict("INVALID_STATUS", "Заявку в этом статусе отменить нельзя");
        }
        jdbc.update("UPDATE orders SET status = 'CANCELLED', cancel_reason = ? WHERE id = ?",
                blankToNull(reason), orderId);
        jdbc.update("UPDATE bids SET status = 'REJECTED' WHERE order_id = ? AND status = 'PENDING'", orderId);
        return get(userId, Set.of(), orderId);
    }

    // ------------------------------------------------------------ отклики

    @Transactional
    public BidDto placeBid(UUID specialistId, UUID orderId, BidInput in) {
        requireApprovedSpecialist(specialistId);
        Row order = lockRow(orderId);
        if (order.clientId.equals(specialistId)) {
            throw ApiException.forbidden("OWN_ORDER", "Нельзя откликнуться на собственную заявку");
        }
        if (!"OPEN".equals(order.status)) {
            throw ApiException.conflict("ORDER_NOT_OPEN", "Заявка уже не принимает отклики");
        }
        if (exists("SELECT 1 FROM bids WHERE order_id = ? AND specialist_id = ?", orderId, specialistId)) {
            throw ApiException.conflict("BID_EXISTS", "Вы уже откликнулись на эту заявку");
        }
        UUID id = jdbc.queryForObject("""
                INSERT INTO bids(order_id, specialist_id, price, estimated_hours, message)
                VALUES (?, ?, ?, ?, ?) RETURNING id
                """, UUID.class, orderId, specialistId, in.price(), in.estimatedHours(), blankToNull(in.message()));
        return loadBid(id);
    }

    /** Отклики по заявке: видит только её владелец. Лучшие предложения (дешевле) сверху. */
    @Transactional(readOnly = true)
    public List<BidDto> bidsForOrder(UUID userId, UUID orderId) {
        Row r = loadRow(orderId);
        if (!r.clientId.equals(userId)) throw notFound();
        return jdbc.query(BID_SELECT + " WHERE b.order_id = ? AND b.status <> 'WITHDRAWN' "
                + "ORDER BY (b.status = 'ACCEPTED') DESC, b.price ASC, b.created_at", bidMapper(), orderId);
    }

    @Transactional(readOnly = true)
    public PageResponse<BidDto> myBids(UUID specialistId, int page, int size) {
        int p = Math.max(page, 0);
        int s = Math.min(Math.max(size, 1), 50);
        Long total = jdbc.queryForObject("SELECT count(*) FROM bids WHERE specialist_id = ?", Long.class, specialistId);
        List<BidDto> items = jdbc.query(BID_SELECT + " WHERE b.specialist_id = ? ORDER BY b.created_at DESC "
                + "LIMIT ? OFFSET ?", bidMapper(), specialistId, s, (long) p * s);
        return PageResponse.of(new PageImpl<>(items, PageRequest.of(p, s), total == null ? 0 : total), items);
    }

    @Transactional
    public OrderDto acceptBid(UUID clientId, UUID bidId) {
        List<UUID> found = jdbc.queryForList("SELECT order_id FROM bids WHERE id = ?", UUID.class, bidId);
        if (found.isEmpty()) throw ApiException.notFound("BID_NOT_FOUND", "Отклик не найден");
        UUID orderId = found.get(0);
        // Блокируем заявку: два одновременных «принять» не должны назначить двух мастеров
        Row order = lockRow(orderId);
        if (!order.clientId.equals(clientId)) throw ApiException.notFound("BID_NOT_FOUND", "Отклик не найден");
        if (!"OPEN".equals(order.status)) {
            throw ApiException.conflict("ORDER_NOT_OPEN", "По заявке уже выбран мастер или она отменена");
        }
        var bid = jdbc.queryForMap("SELECT specialist_id, price, status FROM bids WHERE id = ?", bidId);
        if (!"PENDING".equals(bid.get("status"))) {
            throw ApiException.conflict("BID_NOT_PENDING", "Отклик отозван или уже обработан");
        }
        BigDecimal price = (BigDecimal) bid.get("price");
        BigDecimal percent = commissionPercent(order.categoryId);
        BigDecimal commission = price.multiply(percent).divide(HUNDRED, 2, RoundingMode.HALF_UP);

        jdbc.update("UPDATE bids SET status = 'ACCEPTED' WHERE id = ?", bidId);
        jdbc.update("UPDATE bids SET status = 'REJECTED' WHERE order_id = ? AND id <> ? AND status = 'PENDING'",
                orderId, bidId);
        jdbc.update("""
                UPDATE orders SET status = 'ASSIGNED', specialist_id = ?, accepted_bid_id = ?, final_price = ?,
                                  commission_percent = ?, commission_amount = ?
                WHERE id = ?
                """, bid.get("specialist_id"), bidId, price, percent, commission, orderId);
        return get(clientId, Set.of(), orderId);
    }

    @Transactional
    public void withdrawBid(UUID specialistId, UUID bidId) {
        List<UUID> found = jdbc.queryForList("SELECT order_id FROM bids WHERE id = ? AND specialist_id = ?",
                UUID.class, bidId, specialistId);
        if (found.isEmpty()) throw ApiException.notFound("BID_NOT_FOUND", "Отклик не найден");
        lockRow(found.get(0));           // сериализуем с «принять»
        int n = jdbc.update("UPDATE bids SET status = 'WITHDRAWN' WHERE id = ? AND status = 'PENDING'", bidId);
        if (n == 0) throw ApiException.conflict("BID_NOT_PENDING", "Отклик уже принят, отклонён или отозван");
    }

    // ------------------------------------------------------------ внутреннее

    private static final String ORDER_SELECT = """
            SELECT o.*, u.full_name AS client_name, sc.%1$s AS category_name, ci.%2$s AS city_name,
                   (SELECT count(*) FROM bids b WHERE b.order_id = o.id AND b.status <> 'WITHDRAWN') AS bids_count
            FROM orders o
            JOIN users u ON u.id = o.client_id
            JOIN service_categories sc ON sc.id = o.service_category_id
            JOIN cities ci ON ci.id = o.city_id
            """;

    private static final String BID_SELECT = """
            SELECT b.id, b.order_id, o.title AS order_title, b.specialist_id, u.full_name AS specialist_name,
                   COALESCE(rs.rating_sum, 0) AS rsum, COALESCE(rs.rating_count, 0) AS rcnt,
                   b.price, b.estimated_hours, b.message, b.status, b.created_at
            FROM bids b
            JOIN orders o ON o.id = b.order_id
            JOIN users u ON u.id = b.specialist_id
            LEFT JOIN user_rating_stats rs ON rs.user_id = b.specialist_id AND rs.role = 'SPECIALIST'
            """;

    private record Row(UUID id, String status, UUID clientId, String clientName, int categoryId, String categoryName,
                       String title, String description, int cityId, String cityName, String street,
                       String addressDetails, Instant scheduledAt, BigDecimal budgetFrom, BigDecimal budgetTo,
                       int bidsCount, UUID specialistId, UUID acceptedBidId, BigDecimal finalPrice,
                       BigDecimal commissionPercent, BigDecimal commissionAmount, Instant createdAt) {
    }

    private String orderSelect() {
        boolean kk = isKazakh();
        return ORDER_SELECT.formatted(kk ? "name_kk" : "name_ru", kk ? "name_kk" : "name_ru");
    }

    private RowMapper<Row> rowMapper() {
        return (rs, i) -> new Row(rs.getObject("id", UUID.class), rs.getString("status"),
                rs.getObject("client_id", UUID.class), rs.getString("client_name"),
                rs.getInt("service_category_id"), rs.getString("category_name"), rs.getString("title"),
                rs.getString("description"), rs.getInt("city_id"), rs.getString("city_name"),
                rs.getString("street"), rs.getString("address_details"), instant(rs, "scheduled_at"),
                rs.getBigDecimal("budget_from"), rs.getBigDecimal("budget_to"), rs.getInt("bids_count"),
                rs.getObject("specialist_id", UUID.class), rs.getObject("accepted_bid_id", UUID.class),
                rs.getBigDecimal("final_price"), rs.getBigDecimal("commission_percent"),
                rs.getBigDecimal("commission_amount"), instant(rs, "created_at"));
    }

    private RowMapper<BidDto> bidMapper() {
        return (rs, i) -> {
            int cnt = rs.getInt("rcnt");
            Double avg = cnt == 0 ? null : Math.round(rs.getInt("rsum") * 10.0 / cnt) / 10.0;
            return new BidDto(rs.getObject("id", UUID.class), rs.getObject("order_id", UUID.class),
                    rs.getString("order_title"), rs.getObject("specialist_id", UUID.class),
                    rs.getString("specialist_name"), avg, cnt, rs.getBigDecimal("price"),
                    rs.getBigDecimal("estimated_hours"), rs.getString("message"), rs.getString("status"),
                    instant(rs, "created_at"));
        };
    }

    private PageResponse<OrderDto> page(UUID viewerId, String where, List<Object> args, String order, int page,
                                        int size, boolean fullAddress) {
        int p = Math.max(page, 0);
        int s = Math.min(Math.max(size, 1), 50);
        Long total = jdbc.queryForObject("SELECT count(*) FROM orders o" + where, Long.class, args.toArray());
        List<Object> pageArgs = new ArrayList<>(args);
        pageArgs.add(s);
        pageArgs.add((long) p * s);
        List<Row> rows = jdbc.query(orderSelect() + where + " ORDER BY " + order + " LIMIT ? OFFSET ?",
                rowMapper(), pageArgs.toArray());
        List<OrderDto> items = rows.stream()
                .map(r -> toDto(r, fullAddress || viewerId.equals(r.specialistId) || viewerId.equals(r.clientId),
                        myBid(viewerId, r.id)))
                .toList();
        return PageResponse.of(new PageImpl<>(items, PageRequest.of(p, s), total == null ? 0 : total), items);
    }

    private static OrderDto toDto(Row r, boolean showAddress, BidDto myBid) {
        return new OrderDto(r.id, r.status, r.clientId, r.clientName, r.categoryId, r.categoryName, r.title,
                r.description, r.cityId, r.cityName, showAddress ? r.street : null,
                showAddress ? r.addressDetails : null, r.scheduledAt, r.budgetFrom, r.budgetTo, r.bidsCount,
                r.specialistId, r.acceptedBidId, r.finalPrice, r.commissionPercent, r.commissionAmount, myBid,
                r.createdAt);
    }

    private Row loadRow(UUID id) {
        List<Row> rows = jdbc.query(orderSelect() + " WHERE o.id = ?", rowMapper(), id);
        if (rows.isEmpty()) throw notFound();
        return rows.get(0);
    }

    private Row lockRow(UUID id) {
        jdbc.query("SELECT id FROM orders WHERE id = ? FOR UPDATE", (rs, i) -> 1, id);
        return loadRow(id);
    }

    private BidDto myBid(UUID viewerId, UUID orderId) {
        List<BidDto> l = jdbc.query(BID_SELECT + " WHERE b.order_id = ? AND b.specialist_id = ?", bidMapper(),
                orderId, viewerId);
        return l.isEmpty() ? null : l.get(0);
    }

    private BidDto loadBid(UUID id) {
        return jdbc.query(BID_SELECT + " WHERE b.id = ?", bidMapper(), id).get(0);
    }

    private BigDecimal commissionPercent(int categoryId) {
        List<BigDecimal> l = jdbc.queryForList("""
                SELECT percent FROM commission_rules
                WHERE (service_category_id = ? OR service_category_id IS NULL) AND active_from <= now()
                ORDER BY (service_category_id IS NOT NULL) DESC, active_from DESC LIMIT 1
                """, BigDecimal.class, categoryId);
        return l.isEmpty() ? BigDecimal.ZERO : l.get(0);
    }

    private void requireApprovedSpecialist(UUID userId) {
        if (!isApprovedSpecialist(userId)) {
            throw ApiException.forbidden("NOT_APPROVED_SPECIALIST",
                    "Откликаться могут только мастера с одобренной анкетой");
        }
    }

    private boolean isApprovedSpecialist(UUID userId) {
        return exists("SELECT 1 FROM specialist_profiles WHERE user_id = ? AND moderation_status = 'APPROVED'", userId);
    }

    private void requireActive(String table, int id, String code, String message) {
        if (!exists("SELECT 1 FROM " + table + " WHERE id = ? AND is_active", id)) {
            throw ApiException.badRequest(code, message);
        }
    }

    private boolean exists(String sql, Object... args) {
        return !jdbc.queryForList(sql, args).isEmpty();
    }

    private static Instant instant(ResultSet rs, String col) throws SQLException {
        var ts = rs.getTimestamp(col);
        return ts == null ? null : ts.toInstant();
    }

    private static String blankToNull(String s) {
        return s == null || s.isBlank() ? null : s.trim();
    }

    private static boolean isKazakh() {
        return "kk".equals(LocaleContextHolder.getLocale().getLanguage().toLowerCase(Locale.ROOT));
    }

    private static ApiException notFound() {
        return ApiException.notFound("ORDER_NOT_FOUND", "Заявка не найдена");
    }
}
