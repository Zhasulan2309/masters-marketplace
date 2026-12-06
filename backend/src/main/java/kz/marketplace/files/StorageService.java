package kz.marketplace.files;

import java.net.URL;
import java.time.Duration;
import kz.marketplace.common.config.StorageProperties;
import org.springframework.stereotype.Service;
import software.amazon.awssdk.core.sync.RequestBody;
import software.amazon.awssdk.services.s3.S3Client;
import software.amazon.awssdk.services.s3.model.GetObjectRequest;
import software.amazon.awssdk.services.s3.model.HeadObjectRequest;
import software.amazon.awssdk.services.s3.model.HeadObjectResponse;
import software.amazon.awssdk.services.s3.model.NoSuchKeyException;
import software.amazon.awssdk.services.s3.model.PutObjectRequest;
import software.amazon.awssdk.services.s3.presigner.S3Presigner;
import software.amazon.awssdk.services.s3.presigner.model.GetObjectPresignRequest;
import software.amazon.awssdk.services.s3.presigner.model.PutObjectPresignRequest;

/** Низкоуровневая работа с S3/MinIO. Бизнес-правила файлов живут в FileService. */
@Service
public class StorageService {

    private final S3Client s3;
    private final S3Presigner presigner;
    private final StorageProperties props;

    public StorageService(S3Client s3, S3Presigner presigner, StorageProperties props) {
        this.s3 = s3;
        this.presigner = presigner;
        this.props = props;
    }

    /**
     * Ссылка для загрузки файла методом PUT напрямую в хранилище. Тип и размер входят в подпись:
     * клиент обязан отправить ровно такой Content-Type и Content-Length, иначе хранилище откажет.
     */
    public URL presignUpload(String bucket, String key, String contentType, long contentLength) {
        PutObjectRequest put = PutObjectRequest.builder()
                .bucket(bucket).key(key).contentType(contentType).contentLength(contentLength).build();
        return presigner.presignPutObject(PutObjectPresignRequest.builder()
                .signatureDuration(props.uploadUrlTtl())
                .putObjectRequest(put)
                .build()).url();
    }

    /** Временная ссылка на скачивание приватного файла. */
    public URL presignDownload(String bucket, String key, Duration ttl) {
        GetObjectRequest get = GetObjectRequest.builder().bucket(bucket).key(key).build();
        return presigner.presignGetObject(GetObjectPresignRequest.builder()
                .signatureDuration(ttl)
                .getObjectRequest(get)
                .build()).url();
    }

    /** Метаданные загруженного объекта; null, если файла нет (клиент не загрузил). */
    public HeadObjectResponse head(String bucket, String key) {
        try {
            return s3.headObject(HeadObjectRequest.builder().bucket(bucket).key(key).build());
        } catch (NoSuchKeyException e) {
            return null;
        }
    }

    /** Загрузка самим бэком (демо-данные, сгенерированные файлы). */
    public void putObject(String bucket, String key, String contentType, byte[] bytes) {
        s3.putObject(PutObjectRequest.builder().bucket(bucket).key(key).contentType(contentType).build(),
                RequestBody.fromBytes(bytes));
    }
}
