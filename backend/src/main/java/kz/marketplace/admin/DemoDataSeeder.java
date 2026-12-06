package kz.marketplace.admin;

import java.nio.charset.StandardCharsets;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import kz.marketplace.catalog.CityRepository;
import kz.marketplace.catalog.ServiceCategoryRepository;
import kz.marketplace.common.config.StorageProperties;
import kz.marketplace.files.StorageService;
import kz.marketplace.files.StoredFile;
import kz.marketplace.files.StoredFileRepository;
import kz.marketplace.specialists.SpecialistDocument;
import kz.marketplace.specialists.SpecialistDocumentRepository;
import kz.marketplace.specialists.SpecialistProfile;
import kz.marketplace.specialists.SpecialistProfileRepository;
import kz.marketplace.users.User;
import kz.marketplace.users.UserRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/**
 * Демо-мастера для знакомства с админкой. Включается ТОЛЬКО флагом DEMO_DATA=true (app.bootstrap.demo-data).
 * Не включайте в продакшене: у демо-аккаунтов известный пароль.
 */
@Component
@ConditionalOnProperty(name = "app.bootstrap.demo-data", havingValue = "true")
public class DemoDataSeeder {

    public static final String DEMO_PASSWORD = "demo-password-123";
    private static final Logger log = LoggerFactory.getLogger(DemoDataSeeder.class);

    private record Demo(String name, String slug, String status, String comment, int years, int rate, String bio) {
    }

    /** Одобренные мастера для публичного каталога: имя, категория, город (индекс в списке городов), стаж, ставка, рейтинг. */
    private record Catalog(String name, String slug, int cityIdx, int years, int rate, String bio,
                           int ratingSum, int ratingCount) {
    }

    private static final List<Catalog> CATALOG = List.of(
            new Catalog("Бауыржан Каримов", "plumber", 0, 10, 4500,
                    "Сантехник с опытом: установка бойлеров, разводка труб, замена стояков.", 235, 50),
            new Catalog("Айгерим Нурланова", "electrician", 1, 7, 5500,
                    "Электрика в квартирах и офисах, сборка щитков, умный свет.", 138, 30),
            new Catalog("Сергей Ковалёв", "finishing", 1, 15, 7000,
                    "Ремонт под ключ: черновая и чистовая отделка, стяжка, натяжные потолки.", 96, 20),
            new Catalog("Талгат Жумабеков", "appliance-repair", 2, 9, 4000,
                    "Ремонт холодильников, стиральных машин и кондиционеров на дому.", 62, 14),
            new Catalog("Асель Мусина", "plumber", 2, 4, 3500,
                    "Устранение протечек и засоров, установка раковин и унитазов.", 0, 0),
            new Catalog("Руслан Ибраев", "electrician", 0, 11, 6000,
                    "Монтаж проводки в новостройках, замена автоматов, видеодомофоны.", 187, 40));

    private static final List<Demo> DEMOS = List.of(
            new Demo("Азамат Сериков", "plumber", SpecialistProfile.PENDING, null, 8, 4000,
                    "Монтаж и ремонт сантехники, замена смесителей, устранение засоров."),
            new Demo("Динара Ахметова", "electrician", SpecialistProfile.PENDING, null, 5, 5000,
                    "Электромонтаж, розетки и освещение, диагностика проводки."),
            new Demo("Ерлан Бекенов", "finishing", SpecialistProfile.APPROVED, null, 12, 6000,
                    "Поклейка обоев, штукатурка, покраска, укладка плитки."),
            new Demo("Марат Оспанов", "appliance-repair", SpecialistProfile.REJECTED,
                    "Документ нечитаем, загрузите чёткое фото удостоверения.", 3, 3500,
                    "Ремонт стиральных и посудомоечных машин."));

    private final UserRepository users;
    private final SpecialistProfileRepository profiles;
    private final SpecialistDocumentRepository documents;
    private final StoredFileRepository files;
    private final CityRepository cities;
    private final ServiceCategoryRepository categories;
    private final StorageService storage;
    private final StorageProperties storageProps;
    private final PasswordEncoder encoder;
    private final org.springframework.jdbc.core.JdbcTemplate jdbc;

    public DemoDataSeeder(UserRepository users, SpecialistProfileRepository profiles,
                          SpecialistDocumentRepository documents, StoredFileRepository files, CityRepository cities,
                          ServiceCategoryRepository categories, StorageService storage,
                          StorageProperties storageProps, PasswordEncoder encoder,
                          org.springframework.jdbc.core.JdbcTemplate jdbc) {
        this.jdbc = jdbc;
        this.users = users;
        this.profiles = profiles;
        this.documents = documents;
        this.files = files;
        this.cities = cities;
        this.categories = categories;
        this.storage = storage;
        this.storageProps = storageProps;
        this.encoder = encoder;
    }

    @EventListener(ApplicationReadyEvent.class)
    @Transactional
    public void seed() {
        if (users.existsByEmail("demo.master1@example.com")) {                // уже заполнено
            seedCatalog(encoder.encode(DEMO_PASSWORD));
            return;
        }
        int cityId = cities.findByActiveTrueOrderByIdAsc().get(0).getId();
        String hash = encoder.encode(DEMO_PASSWORD);

        for (int i = 0; i < DEMOS.size(); i++) {
            Demo d = DEMOS.get(i);
            var category = categories.findBySlug(d.slug());
            if (category.isEmpty()) continue;

            User u = new User();
            u.setFullName(d.name());
            u.setEmail("demo.master" + (i + 1) + "@example.com");
            u.setPhone("+7701000000" + (i + 1));
            u.setPasswordHash(hash);
            u.getRoles().add(User.ROLE_CLIENT);
            u.getRoles().add("SPECIALIST");
            u = users.save(u);

            SpecialistProfile p = new SpecialistProfile(u.getId());
            p.setCityId(cityId);
            p.getCategoryIds().add(category.get().getId());
            p.setBio(d.bio());
            p.setExperienceYears(d.years());
            p.setHourlyRateFrom(java.math.BigDecimal.valueOf(d.rate()));
            p.setModerationStatus(d.status());
            p.setModerationComment(d.comment());
            profiles.save(p);

            // Документ нужен тем, кто ждёт проверки или был отклонён; у одобренного он тоже был
            addDemoDocument(u, d.name());
        }
        seedCatalog(hash);
        log.warn("Созданы демо-мастера (demo.master1..4@example.com, пароль {}). Только для разработки!", DEMO_PASSWORD);
    }

    /** Дозаполняет каталог одобренными мастерами с рейтингом. Отдельная проверка: старые базы получат их при перезапуске. */
    private void seedCatalog(String hash) {
        var cityList = cities.findByActiveTrueOrderByIdAsc();
        for (int i = 0; i < CATALOG.size(); i++) {
            Catalog d = CATALOG.get(i);
            String email = "demo.catalog" + (i + 1) + "@example.com";
            var category = categories.findBySlug(d.slug());
            if (category.isEmpty() || users.existsByEmail(email) || cityList.isEmpty()) continue;

            User u = new User();
            u.setFullName(d.name());
            u.setEmail(email);
            u.setPhone("+7702000000" + (i + 1));
            u.setPasswordHash(hash);
            u.getRoles().add(User.ROLE_CLIENT);
            u.getRoles().add("SPECIALIST");
            u = users.save(u);

            SpecialistProfile p = new SpecialistProfile(u.getId());
            p.setCityId(cityList.get(Math.min(d.cityIdx(), cityList.size() - 1)).getId());
            p.getCategoryIds().add(category.get().getId());
            p.setBio(d.bio());
            p.setExperienceYears(d.years());
            p.setHourlyRateFrom(java.math.BigDecimal.valueOf(d.rate()));
            p.setModerationStatus(SpecialistProfile.APPROVED);
            profiles.save(p);
            if (d.ratingCount() > 0) {
                users.flush(); // JdbcTemplate не видит ещё не сброшенных строк JPA
                jdbc.update("INSERT INTO user_rating_stats(user_id, role, rating_sum, rating_count) "
                        + "VALUES (?, 'SPECIALIST', ?, ?) ON CONFLICT DO NOTHING",
                        u.getId(), d.ratingSum(), d.ratingCount());
            }
        }
    }

    /** Кладёт в приватный бакет SVG-«удостоверение». Если хранилище недоступно, мастер остаётся без документа. */
    private void addDemoDocument(User owner, String name) {
        try {
            String key = "demo/" + UUID.randomUUID() + ".svg";
            String svg = """
                    <svg xmlns="http://www.w3.org/2000/svg" width="480" height="300">
                      <rect width="480" height="300" rx="16" fill="#eef2fb" stroke="#2f6fed" stroke-width="3"/>
                      <text x="30" y="60" font-family="sans-serif" font-size="22" fill="#1f2430">ДЕМО-УДОСТОВЕРЕНИЕ</text>
                      <text x="30" y="130" font-family="sans-serif" font-size="28" font-weight="bold" fill="#1f2430">%s</text>
                      <text x="30" y="250" font-family="sans-serif" font-size="14" fill="#6b7280">Тестовый документ, сгенерирован %s</text>
                    </svg>""".formatted(name, Instant.now());
            storage.putObject(storageProps.privateBucket(), key, "image/svg+xml", svg.getBytes(StandardCharsets.UTF_8));
            StoredFile f = files.save(new StoredFile(owner.getId(), storageProps.privateBucket(), key,
                    "image/svg+xml", (long) svg.length(), StoredFile.PRIVATE, StoredFile.READY));
            documents.save(new SpecialistDocument(owner.getId(), "ID_CARD", f.getId()));
        } catch (RuntimeException e) {
            log.warn("Не удалось сохранить демо-документ для {}: {}", name, e.getMessage());
        }
    }
}
