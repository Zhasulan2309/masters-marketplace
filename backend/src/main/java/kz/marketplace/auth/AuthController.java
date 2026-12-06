package kz.marketplace.auth;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import kz.marketplace.auth.AuthDtos.AuthResponse;
import kz.marketplace.auth.AuthDtos.LoginRequest;
import kz.marketplace.auth.AuthDtos.LogoutRequest;
import kz.marketplace.auth.AuthDtos.OtpRequest;
import kz.marketplace.auth.AuthDtos.OtpVerifyRequest;
import kz.marketplace.auth.AuthDtos.RefreshRequest;
import kz.marketplace.auth.AuthDtos.RegisterRequest;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/auth")
public class AuthController {

    private final AuthService auth;

    public AuthController(AuthService auth) {
        this.auth = auth;
    }

    @PostMapping("/otp/request")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void requestOtp(@Valid @RequestBody OtpRequest body) {
        auth.requestOtp(body.phone());
    }

    @PostMapping("/otp/verify")
    public AuthResponse verifyOtp(@Valid @RequestBody OtpVerifyRequest body, HttpServletRequest req) {
        return auth.verifyOtp(body, device(req));
    }

    @PostMapping("/register")
    @ResponseStatus(HttpStatus.CREATED)
    public AuthResponse register(@Valid @RequestBody RegisterRequest body, HttpServletRequest req) {
        return auth.register(body, device(req));
    }

    @PostMapping("/login")
    public AuthResponse login(@Valid @RequestBody LoginRequest body, HttpServletRequest req) {
        return auth.login(body, device(req));
    }

    @PostMapping("/refresh")
    public AuthResponse refresh(@Valid @RequestBody RefreshRequest body, HttpServletRequest req) {
        return auth.refresh(body.refreshToken(), device(req));
    }

    @PostMapping("/logout")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void logout(@RequestBody(required = false) LogoutRequest body) {
        auth.logout(body == null ? null : body.refreshToken());
    }

    private static String device(HttpServletRequest req) {
        String ua = req.getHeader("User-Agent");
        return ua == null ? null : ua.substring(0, Math.min(ua.length(), 255));
    }
}
