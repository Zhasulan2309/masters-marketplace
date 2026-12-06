package kz.marketplace.files;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.PrePersist;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

/** Метаданные файла в таблице files. Сам файл лежит в S3/MinIO. */
@Entity
@Table(name = "files")
public class StoredFile {

    public static final String PUBLIC = "PUBLIC";
    public static final String PRIVATE = "PRIVATE";
    public static final String PENDING = "PENDING";
    public static final String READY = "READY";

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;

    @Column(name = "owner_id")
    private UUID ownerId;

    @Column(nullable = false)
    private String bucket;

    @Column(name = "object_key", nullable = false)
    private String objectKey;

    @Column(name = "content_type", nullable = false)
    private String contentType;

    @Column(name = "size_bytes")
    private Long sizeBytes;

    @Column(nullable = false)
    private String visibility;

    @Column(nullable = false)
    private String status;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    protected StoredFile() {
    }

    public StoredFile(UUID ownerId, String bucket, String objectKey, String contentType,
                      Long sizeBytes, String visibility, String status) {
        this.ownerId = ownerId;
        this.bucket = bucket;
        this.objectKey = objectKey;
        this.contentType = contentType;
        this.sizeBytes = sizeBytes;
        this.visibility = visibility;
        this.status = status;
    }

    @PrePersist
    void onCreate() {
        createdAt = Instant.now();
    }

    public boolean isPrivate() {
        return PRIVATE.equals(visibility);
    }

    public boolean isReady() {
        return READY.equals(status);
    }

    public void markReady(long size) {
        this.sizeBytes = size;
        this.status = READY;
    }

    public UUID getId() { return id; }
    public UUID getOwnerId() { return ownerId; }
    public String getBucket() { return bucket; }
    public String getObjectKey() { return objectKey; }
    public String getContentType() { return contentType; }
    public Long getSizeBytes() { return sizeBytes; }
    public String getVisibility() { return visibility; }
    public String getStatus() { return status; }
}
