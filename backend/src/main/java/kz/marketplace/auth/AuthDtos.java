package kz.marketplace.auth;

import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import kz.marketplace.users.MeResponse;

/** Тела запросов и ответов из раздела Auth в openapi.yaml. */
public final class AuthDtos {

    private AuthDtos() {
    }

    public record OtpRequest(@NotBlank String phone) {
    }

    public record OtpVerifyRequest(
            @NotBlank String phone,
            @NotBlank @Size(max = 12) String code,
            @Size(max = 200) String fullName) {
    }

    public record RegisterRequest(
            @NotBlank @Email @Size(max = 254) String email,
            // bcrypt учитывает только первые 72 байта, поэтому длиннее пароль не принимаем
            @NotBlank @Size(min = 8, max = 72) String password,
            @NotBlank @Size(max = 200) String fullName) {
    }

    public record LoginRequest(@NotBlank @Email String email, @NotBlank String password) {
    }

    public record RefreshRequest(@NotBlank String refreshToken) {
    }

    public record LogoutRequest(String refreshToken) {
    }

    public record AuthResponse(
            String accessToken,
            String refreshToken,
            long expiresIn,
            @JsonProperty("isNewUser") boolean isNewUser,
            MeResponse user) {
    }
}
