package kz.marketplace.auth;

import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface OtpCodeRepository extends JpaRepository<OtpCode, UUID> {

    Optional<OtpCode> findFirstByPhoneOrderByCreatedAtDesc(String phone);

    Optional<OtpCode> findFirstByPhoneAndConsumedAtIsNullAndExpiresAtAfterOrderByCreatedAtDesc(
            String phone, Instant now);

    long countByPhoneAndCreatedAtAfter(String phone, Instant since);

    @Modifying
    @Query("update OtpCode o set o.attempts = o.attempts + 1 where o.id = :id")
    int incrementAttempts(@Param("id") UUID id);

    /** Атомарно «гасит» код. 0 строк = его уже использовал параллельный запрос. */
    @Modifying
    @Query("update OtpCode o set o.consumedAt = :now where o.id = :id and o.consumedAt is null")
    int consume(@Param("id") UUID id, @Param("now") Instant now);

    @Modifying
    @Query("update OtpCode o set o.consumedAt = :now where o.phone = :phone and o.consumedAt is null")
    int invalidateAll(@Param("phone") String phone, @Param("now") Instant now);
}
