package kz.marketplace.specialists;

import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

public interface SpecialistProfileRepository extends JpaRepository<SpecialistProfile, UUID> {
    Page<SpecialistProfile> findByModerationStatus(String status, Pageable pageable);
}
