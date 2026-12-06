package kz.marketplace.common;

import java.util.List;
import org.springframework.data.domain.Page;

/** Формат страницы из openapi.yaml: PageMeta + items. */
public record PageResponse<T>(int page, int size, long totalItems, int totalPages, List<T> items) {

    public static <T> PageResponse<T> of(Page<?> meta, List<T> items) {
        return new PageResponse<>(meta.getNumber(), meta.getSize(), meta.getTotalElements(),
                meta.getTotalPages(), items);
    }
}
