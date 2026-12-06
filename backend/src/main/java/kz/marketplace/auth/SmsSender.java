package kz.marketplace.auth;

/** Отправка SMS. Реализации подключаются по app.sms.provider (Mobizon, SMSC и т.д.). */
public interface SmsSender {
    void send(String phone, String text);
}
