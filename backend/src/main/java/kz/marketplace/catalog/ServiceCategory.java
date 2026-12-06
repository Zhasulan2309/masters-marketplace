package kz.marketplace.catalog;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "service_categories")
public class ServiceCategory {

    @Id
    private Integer id;

    @Column(name = "parent_id")
    private Integer parentId;

    @Column(nullable = false)
    private String slug;

    @Column(name = "name_ru", nullable = false)
    private String nameRu;

    @Column(name = "name_kk", nullable = false)
    private String nameKk;

    @Column(name = "sort_order", nullable = false)
    private int sortOrder;

    @Column(name = "is_active", nullable = false)
    private boolean active;

    protected ServiceCategory() {
    }

    public Integer getId() { return id; }
    public Integer getParentId() { return parentId; }
    public String getSlug() { return slug; }
    public String getNameRu() { return nameRu; }
    public String getNameKk() { return nameKk; }
    public int getSortOrder() { return sortOrder; }
    public boolean isActive() { return active; }
}
