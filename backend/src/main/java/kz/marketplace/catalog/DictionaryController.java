package kz.marketplace.catalog;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import org.springframework.context.i18n.LocaleContextHolder;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** Публичные справочники. Язык названий берётся из заголовка Accept-Language (kk, иначе ru). */
@RestController
@RequestMapping("/api/v1")
public class DictionaryController {

    public record CityDto(int id, String name) {
    }

    public record CategoryDto(int id, Integer parentId, String slug, String name, List<CategoryDto> children) {
    }

    private final CityRepository cities;
    private final ServiceCategoryRepository categories;

    public DictionaryController(CityRepository cities, ServiceCategoryRepository categories) {
        this.cities = cities;
        this.categories = categories;
    }

    @GetMapping("/cities")
    public List<CityDto> cities() {
        boolean kk = isKazakh();
        return cities.findByActiveTrueOrderByIdAsc().stream()
                .map(c -> new CityDto(c.getId(), kk ? c.getNameKk() : c.getNameRu()))
                .toList();
    }

    @GetMapping("/service-categories")
    public List<CategoryDto> serviceCategories() {
        boolean kk = isKazakh();
        Map<Integer, CategoryDto> byId = new LinkedHashMap<>();
        List<ServiceCategory> all = categories.findByActiveTrueOrderBySortOrderAscIdAsc();
        for (ServiceCategory c : all) {
            byId.put(c.getId(), new CategoryDto(c.getId(), c.getParentId(), c.getSlug(),
                    kk ? c.getNameKk() : c.getNameRu(), new ArrayList<>()));
        }
        List<CategoryDto> roots = new ArrayList<>();
        for (CategoryDto dto : byId.values()) {
            CategoryDto parent = dto.parentId() == null ? null : byId.get(dto.parentId());
            (parent == null ? roots : parent.children()).add(dto);
        }
        return roots;
    }

    private static boolean isKazakh() {
        return "kk".equals(LocaleContextHolder.getLocale().getLanguage().toLowerCase(Locale.ROOT));
    }
}
