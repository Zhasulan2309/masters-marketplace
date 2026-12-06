package kz.marketplace.users;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

/**
 * PATCH /me: поля, которых нет в запросе (null), не меняются.
 * avatarFileId добавим вместе с модулем files, когда появится проверка владельца файла.
 */
public record UpdateMeRequest(
        @Size(max = 200) @Pattern(regexp = ".*\\S.*", message = "не может быть пустым") String fullName,
        @Email @Size(min = 3, max = 254) String email,
        @Pattern(regexp = "ru|kk", message = "допустимо ru или kk") String locale) {
}
