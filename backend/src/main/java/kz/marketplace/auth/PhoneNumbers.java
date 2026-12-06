package kz.marketplace.auth;

import kz.marketplace.common.error.ApiException;

/** Приводит казахстанские и российские номера (+7) к виду +7XXXXXXXXXX, как требует БД. */
public final class PhoneNumbers {

    private PhoneNumbers() {
    }

    public static String normalize(String raw) {
        if (raw == null) throw invalid();
        String digits = raw.replaceAll("[^0-9]", "");
        String national;
        if (digits.length() == 10) {
            national = digits;                           // 7011234567
        } else if (digits.length() == 11 && (digits.startsWith("7") || digits.startsWith("8"))) {
            national = digits.substring(1);              // 87011234567 или 77011234567
        } else {
            throw invalid();
        }
        return "+7" + national;
    }

    private static ApiException invalid() {
        return ApiException.badRequest("INVALID_PHONE", "Некорректный номер телефона");
    }
}
