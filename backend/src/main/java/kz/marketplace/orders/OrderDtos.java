package kz.marketplace.orders;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

public final class OrderDtos {

    private OrderDtos() {
    }

    public record OrderInput(
            @NotNull Integer serviceCategoryId,
            @NotBlank @Size(max = 200) String title,
            @Size(max = 4000) String description,
            @NotNull Integer cityId,
            @NotBlank @Size(max = 300) String street,
            @Size(max = 300) String addressDetails,
            Instant scheduledAt,
            @DecimalMin("0") BigDecimal budgetFrom,
            @DecimalMin("0") BigDecimal budgetTo) {
    }

    public record CancelInput(@Size(max = 1000) String reason) {
    }

    public record BidInput(
            @NotNull @DecimalMin("0") BigDecimal price,
            @DecimalMin(value = "0", inclusive = false) BigDecimal estimatedHours,
            @Size(max = 2000) String message) {
    }

    public record BidDto(
            UUID id,
            UUID orderId,
            String orderTitle,
            UUID specialistId,
            String specialistName,
            Double ratingAvg,
            int ratingCount,
            BigDecimal price,
            BigDecimal estimatedHours,
            String message,
            String status,
            Instant createdAt) {
    }

    /** Точный адрес (street, addressDetails) виден только клиенту, админу и выбранному мастеру. */
    public record OrderDto(
            UUID id,
            String status,
            UUID clientId,
            String clientName,
            int serviceCategoryId,
            String categoryName,
            String title,
            String description,
            int cityId,
            String cityName,
            String street,
            String addressDetails,
            Instant scheduledAt,
            BigDecimal budgetFrom,
            BigDecimal budgetTo,
            int bidsCount,
            UUID specialistId,
            UUID acceptedBidId,
            BigDecimal finalPrice,
            BigDecimal commissionPercent,
            BigDecimal commissionAmount,
            BidDto myBid,
            Instant createdAt) {
    }
}
