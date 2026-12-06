package kz.marketplace.specialists;

import jakarta.persistence.CollectionTable;
import jakarta.persistence.Column;
import jakarta.persistence.ElementCollection;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.PrePersist;
import jakarta.persistence.PreUpdate;
import jakarta.persistence.Table;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.HashSet;
import java.util.Set;
import java.util.UUID;

@Entity
@Table(name = "specialist_profiles")
public class SpecialistProfile {

    public static final String DRAFT = "DRAFT";
    public static final String PENDING = "PENDING";
    public static final String APPROVED = "APPROVED";
    public static final String REJECTED = "REJECTED";

    /** Совпадает с id пользователя: у пользователя не больше одного профиля мастера. */
    @Id
    @Column(name = "user_id")
    private UUID userId;

    @Column(name = "city_id", nullable = false)
    private Integer cityId;

    private String bio;

    @Column(name = "experience_years")
    private Integer experienceYears;

    @Column(name = "hourly_rate_from")
    private BigDecimal hourlyRateFrom;

    @Column(name = "moderation_status", nullable = false)
    private String moderationStatus = DRAFT;

    @Column(name = "moderation_comment")
    private String moderationComment;

    @Column(name = "moderated_by")
    private UUID moderatedBy;

    @Column(name = "moderated_at")
    private Instant moderatedAt;

    @Column(name = "is_available", nullable = false)
    private boolean available = true;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    @ElementCollection(fetch = FetchType.EAGER)
    @CollectionTable(name = "specialist_categories", joinColumns = @JoinColumn(name = "user_id"))
    @Column(name = "service_category_id", nullable = false)
    private Set<Integer> categoryIds = new HashSet<>();

    protected SpecialistProfile() {
    }

    public SpecialistProfile(UUID userId) {
        this.userId = userId;
    }

    @PrePersist
    void onCreate() {
        createdAt = Instant.now();
        updatedAt = createdAt;
    }

    @PreUpdate
    void onUpdate() {
        updatedAt = Instant.now();
    }

    public UUID getUserId() { return userId; }
    public Integer getCityId() { return cityId; }
    public void setCityId(Integer cityId) { this.cityId = cityId; }
    public String getBio() { return bio; }
    public void setBio(String bio) { this.bio = bio; }
    public Integer getExperienceYears() { return experienceYears; }
    public void setExperienceYears(Integer experienceYears) { this.experienceYears = experienceYears; }
    public BigDecimal getHourlyRateFrom() { return hourlyRateFrom; }
    public void setHourlyRateFrom(BigDecimal hourlyRateFrom) { this.hourlyRateFrom = hourlyRateFrom; }
    public String getModerationStatus() { return moderationStatus; }
    public void setModerationStatus(String moderationStatus) { this.moderationStatus = moderationStatus; }
    public String getModerationComment() { return moderationComment; }
    public void setModerationComment(String moderationComment) { this.moderationComment = moderationComment; }
    public void setModeratedBy(UUID moderatedBy) { this.moderatedBy = moderatedBy; }
    public void setModeratedAt(Instant moderatedAt) { this.moderatedAt = moderatedAt; }
    public boolean isAvailable() { return available; }
    public void setAvailable(boolean available) { this.available = available; }
    public Instant getUpdatedAt() { return updatedAt; }
    public Set<Integer> getCategoryIds() { return categoryIds; }
}
