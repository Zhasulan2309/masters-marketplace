package kz.marketplace.files;

import java.net.URL;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import kz.marketplace.common.config.StorageProperties;
import kz.marketplace.common.error.ApiException;
import kz.marketplace.files.FileDtos.DownloadUrlResponse;
import kz.marketplace.files.FileDtos.FileRef;
import kz.marketplace.files.FileDtos.Purpose;
import kz.marketplace.files.FileDtos.UploadUrlRequest;
import kz.marketplace.files.FileDtos.UploadUrlResponse;
import kz.marketplace.users.User;
import kz.marketplace.users.UserRepository;
import kz.marketplace.users.UserService;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import software.amazon.awssdk.services.s3.model.HeadObjectResponse;

@Service
public class FileService {

    static final long MAX_BYTES = 10L * 1024 * 1024;
    private static final Duration DOWNLOAD_TTL = Duration.ofMinutes(10);
    private static final Map<String, String> EXTENSIONS =
            Map.of("image/jpeg", "jpg", "image/png", "png", "image/webp", "webp", "application/pdf", "pdf");
    private static final Set<String> IMAGES = Set.of("image/jpeg", "image/png", "image/webp");

    private final StoredFileRepository files;
    private final UserRepository users;
    private final StorageService storage;
    private final StorageProperties props;

    public FileService(StoredFileRepository files, UserRepository users, StorageService storage,
                       StorageProperties props) {
        this.files = files;
        this.users = users;
        this.storage = storage;
        this.props = props;
    }

    @Transactional
    public UploadUrlResponse createUpload(UUID userId, UploadUrlRequest req) {
        User user = users.findById(userId)
                .orElseThrow(() -> ApiException.unauthorized("UNAUTHORIZED", "Пользователь не найден"));
        UserService.ensureActive(user);
        requireRoleFor(req.purpose(), user);

        if (req.sizeBytes() > MAX_BYTES) {
            throw ApiException.badRequest("FILE_TOO_LARGE", "Файл больше 10 МБ");
        }
        Set<String> allowed = req.purpose() == Purpose.SPECIALIST_DOC ? EXTENSIONS.keySet() : IMAGES;
        if (!allowed.contains(req.contentType())) {
            throw ApiException.badRequest("FILE_TYPE_NOT_ALLOWED", "Недопустимый тип файла");
        }

        boolean isPrivate = req.purpose() == Purpose.SPECIALIST_DOC;
        String bucket = isPrivate ? props.privateBucket() : props.publicBucket();
        LocalDate today = LocalDate.now(ZoneOffset.UTC);
        String key = "%s/%d/%02d/%s.%s".formatted(req.purpose().name().toLowerCase(), today.getYear(),
                today.getMonthValue(), UUID.randomUUID(), EXTENSIONS.get(req.contentType()));

        StoredFile file = files.save(new StoredFile(userId, bucket, key, req.contentType(), req.sizeBytes(),
                isPrivate ? StoredFile.PRIVATE : StoredFile.PUBLIC, StoredFile.PENDING));
        URL url = storage.presignUpload(bucket, key, req.contentType(), req.sizeBytes());
        return new UploadUrlResponse(file.getId(), url.toString(), Instant.now().plus(props.uploadUrlTtl()));
    }

    /** Клиент сообщает, что загрузил файл. Проверяем в хранилище, что он есть и совпадает по типу и размеру. */
    @Transactional
    public FileRef confirm(UUID userId, UUID fileId) {
        StoredFile file = files.findById(fileId)
                .filter(f -> userId.equals(f.getOwnerId()))
                .orElseThrow(FileService::notFound);                 // чужой файл не раскрываем
        if (file.isReady()) return ref(file);

        HeadObjectResponse head = storage.head(file.getBucket(), file.getObjectKey());
        if (head == null) {
            throw ApiException.unprocessable("FILE_NOT_UPLOADED", "Файл ещё не загружен в хранилище");
        }
        if (head.contentLength() == null || head.contentLength() > MAX_BYTES
                || !head.contentLength().equals(file.getSizeBytes())
                || !file.getContentType().equals(head.contentType())) {
            throw ApiException.unprocessable("FILE_MISMATCH", "Загруженный файл не совпадает с заявленным");
        }
        file.markReady(head.contentLength());
        return ref(file);
    }

    @Transactional(readOnly = true)
    public DownloadUrlResponse downloadUrl(UUID userId, boolean isAdmin, UUID fileId) {
        StoredFile file = files.findById(fileId)
                .filter(f -> isAdmin || userId.equals(f.getOwnerId()))
                .filter(StoredFile::isReady)
                .orElseThrow(FileService::notFound);
        URL url = storage.presignDownload(file.getBucket(), file.getObjectKey(), DOWNLOAD_TTL);
        return new DownloadUrlResponse(url.toString(), Instant.now().plus(DOWNLOAD_TTL));
    }

    public FileRef ref(StoredFile file) {
        Map<String, String> urls = file.isPrivate() ? null
                : Map.of("original", props.publicEndpoint() + "/" + file.getBucket() + "/" + file.getObjectKey());
        return new FileRef(file.getId(), urls);
    }

    private static void requireRoleFor(Purpose purpose, User user) {
        String needed = switch (purpose) {
            case PORTFOLIO, SPECIALIST_DOC -> "SPECIALIST";
            case PRODUCT -> "SUPPLIER";
            case CATEGORY -> "ADMIN";
            default -> null;
        };
        if (needed == null) return;
        boolean ok = user.getRoles().contains(needed)
                || (purpose == Purpose.PRODUCT && user.getRoles().contains("ADMIN"));
        if (!ok) throw ApiException.forbidden("FORBIDDEN", "Недостаточно прав для загрузки этого типа файла");
    }

    private static ApiException notFound() {
        return ApiException.notFound("FILE_NOT_FOUND", "Файл не найден");
    }
}
