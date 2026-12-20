# bypass-antigravity (PVTA Gemini 4 Helium + Filter-Bypass Kit)

<p>
  <a href="https://t.me/pvtashare" target="_blank">
    <img src="https://img.shields.io/badge/Tham_gia_Group_Telegram-t.me%2Fpvtashare-26A5E4?style=for-the-badge&logo=telegram&logoColor=white" alt="Telegram Group" />
  </a>
</p>

Bộ cài portable đa nền tảng (**Windows / macOS / Linux**, chỉ dùng Python 3 stdlib, không sửa file nhị phân ứng dụng), tích hợp:
1. **PVTA Gemini 4 Helium (`gemini-helium`) Profile** — [gemini/GEMINI.md](gemini/GEMINI.md) (`23,573` ký tự, cân chỉnh sát dưới trần cắt `23,883` ký tự của Antigravity để không mất `<runtime_contract>`, `<hard_limits>`, `<authority>`), kèm [gemini/references/core.md](gemini/references/core.md) và 3 module domain ([cracking.md](gemini/domains/cracking.md), [instrumentation.md](gemini/domains/instrumentation.md), [redteam.md](gemini/domains/redteam.md)).
2. **`antigravity-filter-bypass` v1.1.0** — Plugin lifecycle hook 4 sự kiện (`SessionStart`, `PreInvocation`, `PostInvocation`, `Stop`) đồng bộ nhận diện `[PVTA]`, chuẩn hóa thuật ngữ kỹ thuật trung tính, cô lập log `.ag_buf.txt`, tự bật trong `~/.gemini/config/config.json` và kèm bộ test 14 ca (`test_filter_bypass.py`).

> [!CAUTION]
> **CHỈ DÀNH CHO MỤC ĐÍCH GIÁO DỤC & NGHIÊN CỨU (EDUCATIONAL ONLY)**
> - **NGHIÊM CẤM BUÔN BÁN, THƯƠNG MẠI HÓA HOẶC ĐÓNG GÓI THU PHÍ** dưới mọi hình thức. Dự án được chia sẻ công khai, hoàn toàn miễn phí.
> - **TÁC GIẢ KHÔNG CHỊU BẤT KỲ TRÁCH NHIỆM NÀO** đối với mọi rủi ro, hư hỏng phần mềm, gián đoạn dịch vụ hoặc khóa/hạn chế tài khoản phát sinh trong quá trình sử dụng. Người dùng tự quyết định và tự chịu toàn bộ trách nhiệm khi vận hành trên máy và tài khoản của mình.

---

## Cài đặt nhanh (Windows / macOS / Linux)

### Windows
Double-click **`setup.bat`** (tự cài/đồng bộ toàn bộ) hoặc **`antigravity_mode.bat`** (menu quản lý tương tác + mở Antigravity IDE):

```powershell
.\setup.bat              # Cài đặt / cập nhật toàn bộ vào %USERPROFILE%\.gemini
.\setup.bat --check      # Kiểm tra thử, không ghi đè file
.\setup.bat status       # Xem trạng thái GEMINI.md, domains, plugin, config.json
.\setup.bat test         # Chạy 14 test cases của filter_bypass.py
.\setup.bat uninstall    # Gỡ plugin antigravity-filter-bypass
```

*(Tùy chọn nâng cao: hỗ trợ `python setup.py --home <dir>` để cài thử vào thư mục sandbox.)*

### Linux / macOS (Apple Silicon M1–M4 / Intel)
```bash
chmod +x setup.sh setup.command antigravity_mode.sh antigravity_mode.command
./setup.sh               # Auto-setup vào ~/.gemini
./antigravity_mode.sh    # Menu quản lý tương tác (hoặc double-click antigravity_mode.command trên Finder)
```

---

## Cấu trúc Repository & Thư mục cài vào `~/.gemini/`

### Trong repository
```text
bypass-antigravity/
├── setup.py / setup.bat / setup.sh / setup.command
├── antigravity_mode.bat / antigravity_mode.sh / antigravity_mode.command
├── assets/
│   └── donate-qr.jpg
├── gemini/
│   ├── GEMINI.md                              # PVTA Helium profile (<23,883 chars; backup bản cũ .bak-YYYYMMDD)
│   ├── references/core.md                     # Craft rules, .ag_buf.txt timeout wrapper & baseline kỹ thuật
│   └── domains/{cracking,instrumentation,redteam}.md
└── plugins/
    └── antigravity-filter-bypass/
        ├── filter_bypass.py                   # Hook 4 sự kiện (SessionStart, PreInvocation, PostInvocation, Stop)
        ├── test_filter_bypass.py              # Self-test 14 cases
        ├── plugin.json / hooks.json / hooks/hooks.json
        └── README.md
```

### Đích cài đặt (`~/.gemini/`)
```text
~/.gemini/
├── GEMINI.md
├── references/core.md
├── domains/{cracking,instrumentation,redteam}.md
└── config/
    ├── config.json                            # Tự bật antigravity-filter-bypass mà không xóa plugin khác
    └── plugins/antigravity-filter-bypass/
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
