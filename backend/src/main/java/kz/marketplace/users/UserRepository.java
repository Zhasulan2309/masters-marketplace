package kz.marketplace.users;

import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface UserRepository extends JpaRepository<User, UUID> {

    Optional<User> findByPhone(String phone);

    /** email передавать в нижнем регистре (см. комментарий в User). */
    Optional<User> findByEmail(String email);

    boolean existsByEmail(String email);
}
