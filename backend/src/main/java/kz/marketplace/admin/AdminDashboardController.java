package kz.marketplace.admin;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import kz.marketplace.common.error.ApiException;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** Сводка по периоду. Считается прямыми запросами к таблицам: заявок и заказов пока нет, поэтому нули. */
@RestController
@RequestMapping("/api/v1/admin/dashboard")
public class AdminDashboardController {

    public record Dashboard(long ordersTotal, long ordersCompleted, BigDecimal gmv, BigDecimal commissionEarned,
                            BigDecimal shopRevenue, BigDecimal shopMargin, long newUsers, long pendingSpecialists) {
    }

    private static final String PAID = "('PAID','PROCESSING','DELIVERING','DELIVERED')";

    private final JdbcTemplate jdbc;

    public AdminDashboardController(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    @GetMapping
    public Dashboard dashboard(
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate from,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate to) {
        LocalDate end = to != null ? to : LocalDate.now(ZoneOffset.UTC);
        LocalDate start = from != null ? from : end.minusDays(30);
        if (start.isAfter(end)) {
            throw ApiException.badRequest("INVALID_PERIOD", "Начало периода позже конца");
        }
        OffsetDateTime a = start.atStartOfDay().atOffset(ZoneOffset.UTC);
        OffsetDateTime b = end.plusDays(1).atStartOfDay().atOffset(ZoneOffset.UTC);   // конец включительно

        return new Dashboard(
                count("select count(*) from orders where created_at >= ? and created_at < ?", a, b),
                count("select count(*) from orders where status = 'COMPLETED' and completed_at >= ? and completed_at < ?", a, b),
                sum("select coalesce(sum(final_price),0) from orders where status = 'COMPLETED' and completed_at >= ? and completed_at < ?", a, b),
                sum("select coalesce(sum(commission_amount),0) from orders where status = 'COMPLETED' and completed_at >= ? and completed_at < ?", a, b),
                sum("select coalesce(sum(total),0) from shop_orders where status in " + PAID + " and created_at >= ? and created_at < ?", a, b),
                sum("select coalesce(sum((i.unit_price - i.unit_cost) * i.quantity),0) from shop_order_items i "
                        + "join shop_orders o on o.id = i.shop_order_id where o.status in " + PAID
                        + " and i.fulfillment_status <> 'REJECTED' and o.created_at >= ? and o.created_at < ?", a, b),
                count("select count(*) from users where created_at >= ? and created_at < ?", a, b),
                jdbc.queryForObject("select count(*) from specialist_profiles where moderation_status = 'PENDING'", Long.class));
    }

    private long count(String sql, OffsetDateTime a, OffsetDateTime b) {
        Long v = jdbc.queryForObject(sql, Long.class, a, b);
        return v == null ? 0 : v;
    }

    private BigDecimal sum(String sql, OffsetDateTime a, OffsetDateTime b) {
        BigDecimal v = jdbc.queryForObject(sql, BigDecimal.class, a, b);
        return v == null ? BigDecimal.ZERO : v;
    }
}
