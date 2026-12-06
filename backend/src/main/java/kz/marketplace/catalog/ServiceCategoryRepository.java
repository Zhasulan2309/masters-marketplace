package kz.marketplace.catalog;

import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ServiceCategoryRepository extends JpaRepository<ServiceCategory, Integer> {
    List<ServiceCategory> findByActiveTrueOrderBySortOrderAscIdAsc();

    Optional<ServiceCategory> findBySlug(String slug);
}
