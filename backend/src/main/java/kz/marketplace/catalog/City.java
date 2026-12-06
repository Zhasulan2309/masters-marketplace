package kz.marketplace.catalog;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "cities")
public class City {

    @Id
    private Integer id;

    @Column(name = "name_ru", nullable = false)
    private String nameRu;

    @Column(name = "name_kk", nullable = false)
    private String nameKk;

    @Column(name = "is_active", nullable = false)
    private boolean active;

    protected City() {
    }

    public Integer getId() { return id; }
    public String getNameRu() { return nameRu; }
    public String getNameKk() { return nameKk; }
    public boolean isActive() { return active; }
}
