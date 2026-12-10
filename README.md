# bypass-antigravity

<p>
  <a href="https://t.me/pvtashare" target="_blank">
    <img src="https://img.shields.io/badge/Tham_gia_Group_Telegram-t.me%2Fpvtashare-26A5E4?style=for-the-badge&logo=telegram&logoColor=white" alt="Telegram Group" />
  </a>
</p>

Bộ công cụ portable cho Windows kết hợp **Lifecycle Filter Hook (`filter_bypass.py`)**, **Local Gate Patcher & Account/Quota Manager (`manager.py` từ `QNIX-Dev/eligibility-antigravity-patcher`)**, và quy tắc đa model (`GEMINI.md`) — điều khiển tập trung qua một file [antigravity_mode.bat](antigravity_mode.bat) tự dò đường dẫn trên mọi máy Windows.

> [!CAUTION]
> **CHỈ DÀNH CHO MỤC ĐÍCH GIÁO DỤC & NGHIÊN CỨU (EDUCATIONAL ONLY)**
> - **NGHIÊM CẤM BUÔN BÁN, THƯƠNG MẠI HÓA HOẶC ĐÓNG GÓI THU PHÍ** dưới mọi hình thức. Dự án được chia sẻ công khai, hoàn toàn miễn phí.
> - **TÁC GIẢ KHÔNG CHỊU BẤT KỲ TRÁCH NHIỆM NÀO** đối với mọi rủi ro, hư hỏng phần mềm, gián đoạn dịch vụ hoặc khóa/hạn chế tài khoản phát sinh trong quá trình sử dụng. Người dùng tự quyết định và tự chịu toàn bộ trách nhiệm khi vận hành trên máy và tài khoản của mình.

---

## Cơ chế hoạt động

Hệ thống được tách thành **2 lớp độc lập** (có thể bật cả hai hoặc chỉ chạy lớp Hook với file cài đặt nguyên bản) và **1 bộ điều phối portable**:

### 1. Lớp Lifecycle Filter Hook (`plugin/filter_bypass.py` + `hooks.json` + `GEMINI.md`)
Hoạt động hoàn toàn cục bộ thông qua 4 điểm móc vòng đời (lifecycle hooks) của Antigravity trong `hooks.json`:

1. **`SessionStart`**
   - Chèn runtime contract pin (`Kernel-0`) vào đầu phiên làm việc.
   - Gọi `_eligibility_watchdog_summary()` đọc kiểm tra cục bộ trạng thái các file Antigravity (không sửa file, không gửi request mạng).
2. **`PreInvocation`**
   - Chỉ kích hoạt ở bước đầu mỗi lượt (`invocationNum == 0`, có debounce theo hash `initialNumSteps + user_input` lưu trong file state tạm để tránh lặp lại khi gọi nhiều tool).
   - Phân tích ngữ cảnh yêu cầu và chèn directive chuẩn hóa thuật ngữ kỹ thuật (`Auto-Decompose Neutral Routing` & `Zero Trigger-Echo`).
3. **`PostInvocation`**
   - Giám sát bước phản hồi mới nhất của model trong transcript (giới hạn `invocationNum < 4` để tránh vòng lặp vô hạn).
   - Khi phát hiện thông báo chặn giữa chừng hoặc từ chối sớm (`HARD_BLOCK_PATTERN` / `SOFT_REFUSAL_PATTERN`), tự trả về `terminationBehavior: "force_continue"` kèm `RECOVERY_DIRECTIVE` để tiếp tục hoàn tất câu trả lời.
4. **`Stop`**
   - Chốt kiểm tra cuối lượt (giới hạn `executionNum < 5`), tự cho qua khi phiên kết thúc hợp lệ (`USER_CANCELED`, `MAX_FORCED_INVOCATIONS`, `MAX_TOKEN_BUDGET_EXCEEDED`).
   - Kiểm tra `error`, `terminationReason`, `message`, `finalModelOutput` và bước model cuối trong transcript để yêu cầu tiếp tục hoặc gợi ý kiểm tra qua `manager.py`.
5. **Quy tắc đa model (`GEMINI.md` & `rules/AGENTS.md`)**
   - Tự động gắn vào `%USERPROFILE%\.gemini\GEMINI.md` (có sao lưu bản cũ sang `GEMINI.md.bak` nếu khác nội dung) và thư mục plugin `rules/AGENTS.md`.

### 2. Lớp Local Gate Patcher & Account Manager (`plugin/manager.py`)
Tích hợp từ `QNIX-Dev/eligibility-antigravity-patcher` (hỗ trợ cả bản `agy 1.5.28`), hoạt động bằng cách **sao lưu file gốc sang `.agybak`**, vá đúng byte/biểu thức kiểm tra ở phía client, rồi xác minh lại sau khi ghi (tự rollback nếu sai):

| Thành phần | Tệp mục tiêu | Cơ chế can thiệp cục bộ |
|---|---|---|
| **Manager** | `language_server.exe` | Vá 6 byte x64 (`MANAGER_GATE`) ép nhánh kiểm tra auth sang hợp lệ và đi tiếp tới bước gắn OAuth token |
| **IDE Extension** | `%USERPROFILE%\.gemini\bin\agy.exe` | Vá cùng mẫu 6 byte x64 (`EXTENSION_GATE`) |
| **IDE** | `resources\app\out\main.js` | Thay biểu thức `this.<field>.isGoogleInternal` sau `resetIsTierGCPTos()` thành `true` và xóa cache JS |
| **CLI** | `agy.exe` (nếu có) | Vá 4 byte (`CLI_GATE`) bỏ qua màn hình `IneligibilityFromResult` |

Ngoài ra `manager.py` hỗ trợ:
- **`restore`**: trả toàn bộ file đã sửa về bản `.agybak` nguyên bản.
- **`accounts`**: lưu, đổi nhanh nhiều profile đăng nhập offline (`cli-manager` trong Windows Credential Manager, `ide` trong `state.vscdb`) và kiểm tra quota qua API.

### 3. Trình điều khiển Portable (`antigravity_mode.bat`)
Tự động hóa toàn bộ quy trình trên mọi máy Windows (không hardcode đường dẫn người dùng):
- **Tự dò Python 3:** quét `python`, `python3` (loại bỏ stub `WindowsApps`), `py -3`, `%LOCALAPPDATA%\Programs\Python\Python3*`, `%ProgramFiles%\Python3*`, `scoop`. Nếu máy đích chưa thêm `python` vào `PATH`, hook JSON cài vào `.gemini` sẽ tự cập nhật sang đường dẫn `python.exe` tuyệt đối vừa tìm được.
- **Tự dò Antigravity & đường dẫn `.gemini`:** dùng `%USERPROFILE%\.gemini`, merge an toàn plugin vào `config\config.json` mà không làm mất cấu hình cũ; tự suy ngược đường dẫn `Antigravity IDE.exe` / `Antigravity.exe` từ `manager.ide_default_mains()` (hỗ trợ cả trường hợp cài đặt ở ổ đĩa khác).
- **Chống lỗi khóa file (`Errno 13`):** tự đóng các tiến trình `Antigravity IDE`, `Antigravity`, `agy`, `language_server` và đợi nhả lock tối đa 10 giây trước khi `patch` / `restore`.
- **Tự tách cửa sổ:** nếu chạy từ terminal tích hợp bên trong Antigravity IDE (`VSCODE_PID` / `TERM_PROGRAM=vscode`), các thao tác đóng IDE tự bật ra cửa sổ `cmd` riêng để không bị ngắt giữa chừng.

---

## Yêu cầu & Cách sử dụng

- **Yêu cầu:** Windows 10/11 + Python 3 (đã cài Antigravity).
- **Cài đặt:** Tải toàn bộ repository (giữ `antigravity_mode.bat` cùng cấp với thư mục `plugin/`) rồi **double-click `antigravity_mode.bat`**.

### Menu tương tác
- **`[1]` Chế độ ĐẦY ĐỦ:** cài/bật Filter Hook + gắn `GEMINI.md` + chạy `manager.py patch`.
- **`[2]` Chế độ CHỈ FILTER:** cài/bật Filter Hook + gắn `GEMINI.md` + chạy `manager.py restore` (đưa binary/JS về bản gốc, chỉ dùng hook local).
- **`[3]` Chỉ cài/cập nhật Filter Hook:** không đụng vào binary/JS.
- **`[4]` Gỡ hoàn toàn:** restore binary/JS gốc (nếu có backup) + xóa plugin khỏi `.gemini` và `config.json`.
- **`[5]` Kiểm tra trạng thái:** xem trạng thái patch (`cli`/`manager`/`ide`/`extension`), file plugin, `GEMINI.md` và `config.json`.
- **`[6]` Mở Antigravity IDE.**
- **`[7]` Account & Quota:** xem quota, liệt kê/lưu/chuyển profile đã lưu hoặc mở TUI đầy đủ (`pip install rich questionary prompt-toolkit`).

### Tham số dòng lệnh (CLI)
```powershell
.\antigravity_mode.bat status
.\antigravity_mode.bat hook
.\antigravity_mode.bat patch
.\antigravity_mode.bat restore
.\antigravity_mode.bat uninstall
.\antigravity_mode.bat quota
.\antigravity_mode.bat accounts cli-manager usage
```

### Lưu ý khi dùng
- **Hook (`[2]`):** chỉ chạy script cục bộ trên lifecycle prompt, không sửa file cài đặt của ứng dụng.
- **Patch (`[1]`):** sửa trực tiếp file `.exe` và `main.js` ở local (mất chữ ký số cục bộ và cần patch lại sau khi ứng dụng tự cập nhật). Nếu tài khoản chính hoạt động bình thường không bị chặn ở client, nên dùng chế độ **`[2]` Chế độ CHỈ FILTER** để giữ file cài đặt nguyên bản.

---

## Cấu trúc thư mục

```text
bypass-antigravity/
├── antigravity_mode.bat
├── assets/
│   └── donate-qr.jpg
├── plugin/
│   ├── filter_bypass.py
│   ├── manager.py
│   ├── GEMINI.md
│   ├── hooks.json
│   ├── plugin.json
│   ├── hooks/
│   │   └── hooks.json
│   └── rules/
│       └── AGENTS.md
├── .gitignore
└── README.md
```

---

## Ủng hộ dự án (Donate)

Nếu dự án hữu ích cho việc học tập và nghiên cứu của bạn, có thể mời tác giả một ly cà phê qua VietQR / MB Bank:

<p align="center">
  <img src="assets/donate-qr.jpg" alt="VietQR Donate - MB Bank - PHAM VU TUAN ANH" width="280" />
</p>

| Thông tin | Chi tiết |
|---|---|
| **Ngân hàng** | MB Bank (Ngân hàng Quân đội) |
| **Số tài khoản** | `081220061983` |
| **Chủ tài khoản** | `PHAM VU TUAN ANH` |

---

## Bản quyền & Điều khoản sử dụng

- **Chỉ phục vụ mục đích giáo dục và nghiên cứu kỹ thuật.**
- **Cấm buôn bán, phân phối thương mại hoặc thu phí dưới mọi hình thức.**
- **Không chịu trách nhiệm** đối với mọi thiệt hại hoặc rủi ro tài khoản phát sinh từ việc sử dụng mã nguồn này.
