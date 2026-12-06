package kz.marketplace.specialists;

import java.time.Instant;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import kz.marketplace.admin.AuditService;
import kz.marketplace.catalog.City;
import kz.marketplace.catalog.CityRepository;
import kz.marketplace.catalog.ServiceCategory;
import kz.marketplace.catalog.ServiceCategoryRepository;
import kz.marketplace.common.PageResponse;
import kz.marketplace.common.error.ApiException;
import kz.marketplace.files.StoredFile;
import kz.marketplace.files.StoredFileRepository;
import kz.marketplace.specialists.SpecialistDtos.AdminProfileResponse;
import kz.marketplace.specialists.SpecialistDtos.DocumentDto;
import kz.marketplace.specialists.SpecialistDtos.DocumentInput;
import kz.marketplace.specialists.SpecialistDtos.ModerateInput;
import kz.marketplace.specialists.SpecialistDtos.ProfileInput;
import kz.marketplace.specialists.SpecialistDtos.ProfileResponse;
import kz.marketplace.users.User;
import kz.marketplace.users.UserRepository;
import kz.marketplace.users.UserService;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Жизненный цикл анкеты мастера: DRAFT → (submit) PENDING → (модератор) APPROVED или REJECTED.
 * Отклонённую анкету можно поправить и отправить снова.
 */
@Service
public class SpecialistService {

    private static final int MAX_DOCUMENTS = 10;

    private final SpecialistProfileRepository profiles;
    private final SpecialistDocumentRepository documents;
    private final UserRepository users;
    private final CityRepository cities;
    private final ServiceCategoryRepository categories;
    private final StoredFileRepository files;
    private final AuditService audit;

    public SpecialistService(SpecialistProfileRepository profiles, SpecialistDocumentRepository documents,
                             UserRepository users, CityRepository cities, ServiceCategoryRepository categories,
                             StoredFileRepository files, AuditService audit) {
        this.profiles = profiles;
        this.documents = documents;
        this.users = users;
        this.cities = cities;
        this.categories = categories;
        this.files = files;
        this.audit = audit;
    }

    // ---------------------------------------------------------------- мастер

    @Transactional(readOnly = true)
    public ProfileResponse get(UUID userId) {
        SpecialistProfile p = profiles.findById(userId).orElseThrow(SpecialistService::noProfile);
        return toResponse(p, loadUser(userId), documents.findByUserIdOrderByCreatedAtAsc(userId));
    }

    @Transactional
    public ProfileResponse upsert(UUID userId, ProfileInput in) {
        User user = loadUser(userId);
        UserService.ensureActive(user);

        City city = cities.findById(in.cityId()).filter(City::isActive)
                .orElseThrow(() -> ApiException.badRequest("INVALID_CITY", "Неизвестный город"));
        Set<Integer> categoryIds = new HashSet<>(in.categoryIds());
        List<ServiceCategory> found = categories.findAllById(categoryIds);
        if (found.size() != categoryIds.size() || found.stream().anyMatch(c -> !c.isActive())) {
            throw ApiException.badRequest("INVALID_CATEGORY", "Неизвестная категория услуг");
        }

        SpecialistProfile p = profiles.findById(userId).orElse(null);
        boolean isNew = p == null;
        if (isNew) {
            p = new SpecialistProfile(userId);
            user.getRoles().add("SPECIALIST");
        }
        boolean criticalChange = !isNew
                && (!city.getId().equals(p.getCityId()) || !categoryIds.equals(p.getCategoryIds()));

        p.setCityId(city.getId());
        p.getCategoryIds().clear();
        p.getCategoryIds().addAll(categoryIds);
        p.setBio(in.bio());
        p.setExperienceYears(in.experienceYears());
        p.setHourlyRateFrom(in.hourlyRateFrom());

        // Уже одобренный мастер не должен самостоятельно менять город и специализацию без повторной проверки
        if (criticalChange && SpecialistProfile.APPROVED.equals(p.getModerationStatus())) {
            p.setModerationStatus(SpecialistProfile.PENDING);
            p.setModerationComment(null);
        }
        p = profiles.save(p);
        return toResponse(p, user, documents.findByUserIdOrderByCreatedAtAsc(userId));
    }

    @Transactional
    public DocumentDto addDocument(UUID userId, DocumentInput in) {
        profiles.findById(userId).orElseThrow(SpecialistService::noProfile);
        if (documents.countByUserId(userId) >= MAX_DOCUMENTS) {
            throw ApiException.unprocessable("TOO_MANY_DOCUMENTS", "Не больше " + MAX_DOCUMENTS + " документов");
        }
        StoredFile file = files.findById(in.fileId())
                .filter(f -> userId.equals(f.getOwnerId()))
                .orElseThrow(() -> ApiException.notFound("FILE_NOT_FOUND", "Файл не найден"));
        if (!file.isReady() || !file.isPrivate()) {
            throw ApiException.unprocessable("INVALID_FILE",
                    "Файл должен быть загружен и подтверждён как документ мастера");
        }
        SpecialistDocument d = documents.save(new SpecialistDocument(userId, in.docType(), file.getId()));
        return new DocumentDto(d.getId(), d.getDocType(), d.getFileId());
    }

    @Transactional
    public ProfileResponse submit(UUID userId) {
        SpecialistProfile p = profiles.findById(userId).orElseThrow(SpecialistService::noProfile);
        String status = p.getModerationStatus();
        if (!SpecialistProfile.DRAFT.equals(status) && !SpecialistProfile.REJECTED.equals(status)) {
            throw ApiException.conflict("INVALID_STATUS", "Анкета уже отправлена или одобрена");
        }
        if (documents.countByUserId(userId) == 0) {
            throw ApiException.unprocessable("DOCUMENT_REQUIRED", "Добавьте хотя бы один документ");
        }
        p.setModerationStatus(SpecialistProfile.PENDING);
        return toResponse(p, loadUser(userId), documents.findByUserIdOrderByCreatedAtAsc(userId));
    }

    @Transactional
    public void setAvailability(UUID userId, boolean available) {
        profiles.findById(userId).orElseThrow(SpecialistService::noProfile).setAvailable(available);
    }

    // ---------------------------------------------------------------- админ

    @Transactional(readOnly = true)
    public PageResponse<AdminProfileResponse> adminList(String status, int page, int size) {
        // Самые давние сверху: кто дольше ждёт модерации, того проверяем первым
        Pageable pageable = PageRequest.of(page, Math.min(Math.max(size, 1), 100), Sort.by("updatedAt").ascending());
        Page<SpecialistProfile> result = status == null
                ? profiles.findAll(pageable) : profiles.findByModerationStatus(status, pageable);

        List<UUID> ids = result.getContent().stream().map(SpecialistProfile::getUserId).toList();
        Map<UUID, User> usersById = users.findAllById(ids).stream().collect(Collectors.toMap(User::getId, u -> u));
        Map<UUID, List<DocumentDto>> docsByUser = new HashMap<>();
        for (SpecialistDocument d : documents.findByUserIdIn(ids)) {
            docsByUser.computeIfAbsent(d.getUserId(), k -> new java.util.ArrayList<>())
                    .add(new DocumentDto(d.getId(), d.getDocType(), d.getFileId()));
        }
        Map<Integer, String> cityNames = cities.findAll().stream()
                .collect(Collectors.toMap(City::getId, City::getNameRu));
        Map<Integer, String> categoryNames = categories.findAll().stream()
                .collect(Collectors.toMap(ServiceCategory::getId, ServiceCategory::getNameRu));

        List<AdminProfileResponse> items = result.getContent().stream().map(p -> {
            User u = usersById.get(p.getUserId());
            return new AdminProfileResponse(p.getUserId(), u.getFullName(), u.getPhone(), u.getEmail(),
                    cityNames.get(p.getCityId()),
                    p.getCategoryIds().stream().sorted().map(categoryNames::get).toList(),
                    p.getBio(), p.getExperienceYears(), p.getHourlyRateFrom(), p.getModerationStatus(),
                    p.getModerationComment(), docsByUser.getOrDefault(p.getUserId(), List.of()), p.getUpdatedAt());
        }).toList();
        return PageResponse.of(result, items);
    }

    @Transactional
    public ProfileResponse moderate(UUID adminId, UUID specialistId, ModerateInput in) {
        SpecialistProfile p = profiles.findById(specialistId)
                .orElseThrow(() -> ApiException.notFound("PROFILE_NOT_FOUND", "Анкета не найдена"));
        if (!SpecialistProfile.PENDING.equals(p.getModerationStatus())) {
            throw ApiException.conflict("INVALID_STATUS", "Анкета не ожидает проверки");
        }
        String comment = in.comment() == null ? null : in.comment().trim();
        if (SpecialistProfile.REJECTED.equals(in.decision()) && (comment == null || comment.isEmpty())) {
            throw ApiException.badRequest("COMMENT_REQUIRED", "При отказе укажите причину");
        }
        p.setModerationStatus(in.decision());
        p.setModerationComment(comment == null || comment.isEmpty() ? null : comment);
        p.setModeratedBy(adminId);
        p.setModeratedAt(Instant.now());

        Map<String, Object> details = new HashMap<>();
        details.put("decision", in.decision());
        if (comment != null && !comment.isEmpty()) details.put("comment", comment);
        audit.log(adminId, "SPECIALIST_" + in.decision(), "specialist_profile", specialistId.toString(), details);

        return toResponse(p, loadUser(specialistId), documents.findByUserIdOrderByCreatedAtAsc(specialistId));
    }

    // ---------------------------------------------------------------- вспомогательное

    private User loadUser(UUID id) {
        return users.findById(id)
                .orElseThrow(() -> ApiException.unauthorized("UNAUTHORIZED", "Пользователь не найден"));
    }

    private static ProfileResponse toResponse(SpecialistProfile p, User user, List<SpecialistDocument> docs) {
        return new ProfileResponse(p.getUserId(), user.getFullName(), p.getCityId(),
                p.getCategoryIds().stream().sorted().toList(), p.getBio(), p.getExperienceYears(),
                p.getHourlyRateFrom(), p.getModerationStatus(), p.getModerationComment(), p.isAvailable(),
                docs.stream().map(d -> new DocumentDto(d.getId(), d.getDocType(), d.getFileId())).toList());
    }

    private static ApiException noProfile() {
        return ApiException.notFound("PROFILE_NOT_FOUND", "Профиль мастера не создан");
    }
}
