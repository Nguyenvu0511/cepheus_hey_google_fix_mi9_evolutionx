# Sửa "Hey Google" cho Xiaomi Mi 9 (cepheus) chạy EvolutionX 11.8

🇬🇧 [Read in English](README.md)

Module KernelSU giúp gọi "Hey Google" / "Ok Google" ở khoảng cách bình thường trên Mi 9 chạy EvolutionX 11.8 (Android 16).

**Tải về:** [cepheus_hey_google_fix_v2.zip](cepheus_hey_google_fix_v2.zip)

SHA-256: `643768e6f697f45d265efbefd8b1cfaefbe41444fa24dd7237ddad23b33326b8`

## Lỗi gặp phải

Đã bật "Hey Google" và đăng ký giọng nói, nhưng gọi thì máy không phản ứng, hoặc phải nói sát mic mới nghe.

## Đã thử trên

| | |
|---|---|
| Máy | Xiaomi Mi 9 (`cepheus`) |
| ROM | EvolutionX 11.8, Android 16 |
| Root | KernelSU-Next v1.0.5 kèm `meta-overlayfs` |

Module mới chỉ được thử trên đúng cấu hình này. Magisk, ROM khác và máy khác đều chưa thử. **Đừng cài lên dòng máy khác.**

## Cách cài

1. Nếu đang dùng bản cũ của module này, cứ cài đè lên. Hai bản cùng ID nên bản cũ sẽ được thay thế.
2. Mở ứng dụng KernelSU → Module → Cài đặt, rồi chọn file zip. Đừng flash trong recovery.
3. Khởi động lại máy.
4. **Mở khóa máy một lần.** Trước lần mở khóa đầu tiên, Google chưa nạp được mẫu giọng của bạn.
5. Chờ khoảng 15 giây rồi gọi "Hey Google".

Nếu vẫn không được, kiểm tra xem "Hey Google" đã bật trong cài đặt ứng dụng Google chưa, rồi đăng ký lại giọng nói.

## Nguyên nhân

Mic không hỏng. Việc nhận "Hey Google" có hai bước:

1. Một con chip tiết kiệm điện (DSP) luôn chờ nghe câu gọi.
2. Chip chuyển đoạn tiếng đã thu cho ứng dụng Google, để Google kiểm tra lại câu gọi và so với giọng của bạn.

ROM này có hai thư viện âm thanh, và cả hai cùng được nạp:

- `audio.primary.cepheus.so` lo việc ghi âm.
- `audio.primary.msmnile.so` là nơi `sound_trigger.primary.msmnile.so` đăng ký các phiên thu "Hey Google".

Khi Google xin đoạn tiếng đã thu, thư viện ghi âm không biết phiên đó nên mở mic thường. Lúc ấy câu gọi đã nói xong rồi. Google không nghe thấy gì và từ chối sau 3 giây chờ.

Nói ngắn gọn: chip nghe thấy bạn, nhưng Google nhận nhầm đoạn tiếng.

## Module làm gì

Sau khi Android khởi động xong, `service.sh` sẽ:

1. Gắn (bind mount) `audio.primary.cepheus.so` đè lên `audio.primary.msmnile.so`, để hai tên cùng nạp một thư viện và dùng chung phiên thu.
2. Gắn file `sound_trigger_mixer_paths_wcd9340.xml` đã sửa. File này chuyển mic chờ nghe từ `ADC1` sang `ADC3` và sửa đường tham chiếu tiếng vọng (`QUAT_MI2S_RX`, hai kênh).
3. Chờ kết thúc cuộc gọi nếu có, rồi khởi động lại dịch vụ âm thanh một lần. Âm thanh có thể mất vài giây sau khi bật máy.

Module không sửa phân vùng nào, các phần gắn sẽ mất khi khởi động lại. Script chỉ chạy sau khi máy khởi động xong nên khó gây treo logo. Nếu thiếu một trong hai thư viện, nó không thay đổi gì. Nếu dịch vụ âm thanh không chạy lại được, nó tự gỡ phần gộp thư viện.

## Kết quả thử

Câu gọi được phát từ laptop bằng giọng máy, kết quả đọc từ log điện thoại.

| | Trước | Sau |
|---|---|---|
| Google nhận được tiếng và nhận ra câu gọi | Không | Có |
| Chip bắt được khi gọi lặp | 4/4 (âm lượng laptop 100) | 12/12 (âm lượng laptop 40) |

Sau khi khởi động lại, chip bắt được 3/4 lần. Tiếng phát rất nhỏ thì có lúc trượt. Giọng máy bị Google từ chối là đúng, vì không khớp giọng đã đăng ký. Chủ máy sau đó xác nhận gọi ở 50 cm và 2 m đều ổn.

## Kiểm tra module đã chạy chưa

Trong shell root (`adb shell`, rồi `su`):

```sh
cat /data/adb/modules/cepheus_hey_google_fix/fix.log
```

| Log ghi | Ý nghĩa |
|---|---|
| `ok, audio HAL pid ...` | Bản sửa đang chạy |
| `already unified` | Hai thư viện đã là một, không cần làm gì |
| `library missing, nothing changed` | ROM của bạn không có cấu trúc này, module không áp dụng được |
| `mic config not mounted` | Chưa đổi được mic, nhưng phần gộp thư viện vẫn có thể chạy |
| `mount failed` | Chưa gộp được thư viện |
| `audio HAL did not start, reverting` | Đã gỡ phần gộp thư viện. Hãy xóa module |

Bạn cũng có thể gọi "Hey Google" rồi tìm dòng này. Trước khi sửa, dòng này không xuất hiện:

```sh
logcat -d | grep "is sound trigger"
```

## Gỡ module

Xóa module trong ứng dụng KernelSU rồi khởi động lại.

Sau khi cập nhật ROM, hãy tắt module trước và thử lại "Hey Google". ROM mới có thể không cần module nữa.

## Báo lỗi

Mở issue, ghi phiên bản ROM, loại root và phiên bản, nội dung `fix.log` và kết quả lệnh:

```sh
ls -li /vendor/lib/hw/audio.primary.* /vendor/lib/hw/sound_trigger.primary.*
```

## Các file

- `cepheus_hey_google_fix_v2.zip`: module để cài
- `module/`: các file bên trong, để xem

Bạn tự chịu rủi ro khi dùng. Nhớ sao lưu dữ liệu trước.
