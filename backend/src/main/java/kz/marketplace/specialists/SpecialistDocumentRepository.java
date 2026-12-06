package kz.marketplace.specialists;

import java.util.Collection;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface SpecialistDocumentRepository extends JpaRepository<SpecialistDocument, UUID> {
    List<SpecialistDocument> findByUserIdOrderByCreatedAtAsc(UUID userId);

    List<SpecialistDocument> findByUserIdIn(Collection<UUID> userIds);

    long countByUserId(UUID userId);
}
