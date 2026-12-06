package kz.marketplace.auth;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

import kz.marketplace.common.error.ApiException;
import org.junit.jupiter.api.Test;

class PhoneNumbersTest {

    @Test
    void normalizesCommonFormats() {
        assertEquals("+77011234567", PhoneNumbers.normalize("+7 (701) 123-45-67"));
        assertEquals("+77011234567", PhoneNumbers.normalize("8 701 123 45 67"));
        assertEquals("+77011234567", PhoneNumbers.normalize("77011234567"));
        assertEquals("+77011234567", PhoneNumbers.normalize("7011234567"));
    }

    @Test
    void rejectsGarbage() {
        for (String bad : new String[] {null, "", "abc", "12345", "+1 202 555 0100", "+7701123456789"}) {
            assertThrows(ApiException.class, () -> PhoneNumbers.normalize(bad), String.valueOf(bad));
        }
    }
}
