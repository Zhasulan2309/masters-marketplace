package kz.marketplace.common.error;

import java.util.List;

public record ApiError(String code, String message, List<FieldDetail> details) {

    public record FieldDetail(String field, String message) {
    }

    public static ApiError of(String code, String message) {
        return new ApiError(code, message, List.of());
    }
}
